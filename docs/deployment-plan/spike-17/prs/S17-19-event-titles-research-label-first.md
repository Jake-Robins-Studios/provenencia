# S17-19 — Event titles: research label first

**Status:** Landed in [#1153](https://github.com/Jake-Robins-Studios/provenencia/pull/1153) (2026-12-04)
**Landed:** The version went to 0.71.6 as planned. Review added a `searchindex.ProjectionVersion` bump, 16 to 17, which the plan's Design did not name, so Open reprojects Events labelled before this PR.
**Spike / slice:** Spike 17 · Slice 6 — Working labels
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every Conclusion surface already draws a label title in italic; only which Events get one changes)
**Board:** —
**Depends on:** S17-14 (landed #1122), S17-16 (landed #1080)
**Blocks:** —
**Branch:** `s17-19-event-titles-research-label-first`
**Version bump:** patch — a title-order fix in an existing feature; the `EventTitle.label` wire field narrows to the label that titled, and the app and the dylib ship together ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (the proto mapping only), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md) (the Event matcher only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/searchable-kinds.mdc`
**Context:** [S17-19 scope entry](../deployment-plan.md#s17-19--event-titles-research-label-first); [working-labels.md § Event titles](../working-labels.md#event-titles-the-label-before-the-generated-title); working rule "A research label and a card label are separate inputs to the title rule"; [`macos-client-patterns.md`](../../../macos-client-patterns.md) "Go returns structures; Swift makes text"
**Planned:** 2026-12-04 against `main` @ `c17f9ce`
**Review:** [`S17-19-event-titles-research-label-first.review.md`](S17-19-event-titles-research-label-first.review.md) — Fits; Ready (two rounds)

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

An Event's research label (S17-14) titles it on every Conclusion surface that reads the Event summary: page, Events list, Person Timeline, Promote's anchor rows, the provenance sheet's owner line and search. Today it titles an Event only with no recorded name and no subjects, so "James's baptism?" hides behind "Birth of James Smith". Graph cards title as today.

**Why now.** S17-14 put a research label editor on every Conclusion page; on an Event with subjects the edit has no visible effect (user, 2026-12-03; decided 2026-12-04).

**What stays.** Everything [working-labels.md § What stays](../working-labels.md#event-titles-the-label-before-the-generated-title) lists, and the graph's order.

## 2. User stories

**US-1.** As a researcher, when I label an Event that has subjects, every Conclusion surface titles it by my label, so I recognise it as I named it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Event with one subject James Smith, type birth, research label "James's baptism?" | Summary rule `label`, title source `label`; the page, Events list, Timeline and Promote anchor row read "*James's baptism?*" |
| AC-1.2 | Same Event, label cleared | Rule `subject`; "Birth of James Smith" in roman |
| AC-1.3 | Event with recorded name "The Great Fire" and research label "Grandpa's fire" | Rule `recorded_name`; "The Great Fire" |
| AC-1.4 | Research label "  " (blank) and one subject | Rule `subject` |
| AC-1.5 | Omnibar query "baptism" with the AC-1.1 Event | The hit's title is "*James's baptism?*" |

**US-2.** As a researcher, the Evidence graph keeps titling cards from the record, so a card reads what its Source says.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Graph card for the promoted Event of AC-1.1 (its handle labelled) | Card reads "Birth of James Smith" |
| AC-2.2 | Graph card with card label "Grandpa's birth" and one subject | Rule `subject` (as today) |
| AC-2.3 | Graph card with card label and no subjects, type fire at York | Rule `label`; the card label (as today) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `eventtitle.Parts` holds `ResearchLabel` and `CardLabel`; `Choose` tries the research label after the recorded name through `conclusiontitle.Choose`, the card label where the label is tried today | STEP-1, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3 |
| Each caller fills its own layer's label; the wire carries the label that titled; search titles a label-titled Event through its shared label step (§6 Go core, FFI) | STEP-2, AC-1.1, AC-1.5, AC-2.1 |
| A test helper for the research label write, used by the new test and the existing copies | STEP-2 |

| Out | Home |
| --- | --- |
| Promote's label prompt and its "titled by its ref" flag | S17-15 |
| A subtitle showing the generated title under a label title | not planned (working-labels.md § What stays) |
| Indexing the generated title or subject names as search secondary lines for a label-titled Event | not planned (working-labels.md § What stays) |
| A kind-registry slot for a generated fallback title (a household titled from its members) | not planned; D-2 leaves the composition each such kind would copy |
| `eventMatchTitle`'s ref branch indexing the full ref as a title; delete impact titling an unlabelled Event by its ref, not its generated title | not planned here; logged in the review log for S17-99 triage |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Matrix | `core/eventtitle/eventtitle.go` `Parts.Label`, `Choose` | One label input, tried fifth after the subjects rules; the comments state that order |
| Matrix tests | `core/eventtitle/eventtitle_test.go` `TestChoose` | "subjects win over the label" and "the label wins over type and place" use `Parts.Label` |
| Shared rule | `core/conclusiontitle/conclusiontitle.go` `Choose(named, label)` | Name, else label, else ref; eventtitle reads only `Label` from it |
| Conclusion caller | `core/database/conclusionsummaries/events.go` `eventTitle` | Passes `h.Entity.Label` (the research label) as `Parts.Label`, so it reaches the graph position |
| Graph caller | `core/database/grapheventtitles/grapheventtitles.go` `assemble` | Passes `e.label` (`subjects.label`, the card label) as `Parts.Label` |
| Wire | `api/ffi/handlers/event_titles.go` `eventTitleProto` | `Label: p.Parts.Label` |
| Search | `core/database/searchindex/handles.go` `eventMatchTitle`, `matchText` | `eventMatchTitle`'s `RuleLabel` returns `p.Parts.Label`, beside `matchText`'s shared step that titles a `SourceLabel` row from `h.label` when the matcher's title is empty |
| Label write in tests | `core/database/canonicalentities/canonicalentities_test.go` `TestSetLabel` (`set` closure and three inline copies); `core/search/handles_test.go` `TestHandleSearchFindsOrganizations` | Each writes the audited label write by hand |
| Swift | `macos/App/Platform/EventTitleDisplay.swift` `titleSource(_ summary:)` → `ConclusionSummaryDisplay.titleSource` | Draws `entity.label` for a `.label` source whatever the rule; the graph path draws `title.label`. Correct; only its doc comment goes false (§6 macOS) |
| Tests | `core/database/conclusionsummaries/walks_test.go` "each event's title rule comes from its own parts"; `core/database/grapheventtitles/grapheventtitles_test.go` table with "the subject wins over the label"; `api/ffi/handlers/conclusion_summaries_test.go` `TestEventTitleProtoCarriesTheTypeOrigin`; `core/database/searchindex/searchindex_test.go` `TestMatchTextLabelFollowsTitleSource` | None covers a research label on an Event with subjects |

**Precedent.** S17-16 (#1080) moved the name-label-ref choice into `conclusiontitle.Choose` and had every kind's summary call it (`PersonSummary.TitleSource`, `keptNamesTitleSource`). Copy that: eventtitle calls the shared rule for its first two steps instead of restating them.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Parts` gets two fields, `ResearchLabel` and `CardLabel`; `Label` goes. Each caller fills only its own (§6 Go core) | Working rule "A research label and a card label are separate inputs"; a removed `Label` makes the compiler find every caller | One `Label` plus a mode flag — a flag hides which data each layer passes |
| D-2 | `Choose` opens with `conclusiontitle.Choose(p.RecordedName != "", p.ResearchLabel)`: `SourceName` → `RuleRecordedName`, `SourceLabel` → `RuleLabel`, `SourceRef` → the generated matrix (subjects, couple, subjects et al., `CardLabel`, type at place, type, ref) | The shared rule owns name-label; the Event's generated matrix stands where the ref would, so a later kind with a generated title composes the same way | A generated-fallback slot in the kind reader table (`conclusionsummaries` `readerOf`) — no second kind has a generated title in the map or ideas (a household's title is its working label, organizations.md) |
| D-3 | One `RuleLabel` for both labels; no new wire value | Both draw as an italic label | Two rules — a proto and Swift change that draws nothing different |
| D-4 | `func (p Plan) Label() string` *(new)*: for `RuleLabel`, `ResearchLabel` when non-blank, else `CardLabel`; for every other rule `""`. Only `eventTitleProto` reads it | The graph needs to know which label titled; the wire `label` field means "the label the rule reads" | Filling `label` with whichever field is non-empty — wrong when a test fills both |
| D-5 | Trim both labels with `conclusiontitle.Label` in `Choose` | The one label normalizer (S17-16) | — |
| D-6 | No Swift code or test change; `eachSourceDrawsNameLabelOrRefForEveryKind` already pins that a `.label` source draws the research label whatever the rule. The map's `EventTitleDisplayTests` and `EventDetailTests` need no update | Swift draws the engine's choice ([`macos-client-patterns.md`](../../../macos-client-patterns.md)) | A new Swift test — it repeats that one |
| D-7 | Search titles a label-titled Event through `matchText`'s shared label step: `eventMatchTitle` returns `""` for `RuleLabel` | One label-title path for every kind (`matcherByKind` comment) | `eventMatchTitle` returning `Plan.Label()` — a second path beside `matchText`'s |
| D-8 | `canonicalentitiestest.SetLabel` *(new)* runs the audited label write for tests; T-4 and `TestHandleSearchFindsOrganizations` use it; `TestSetLabel` keeps its own calls, since it tests the write's errors | This PR would add the third hand copy; the `<pkg>test` pattern (`subjectstest`, `promotetest`) | A third copy |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `eventtitle.Parts.ResearchLabel`, `Parts.CardLabel` *(new; replace `Parts.Label`)* | field | `Parts.Label` | It is the one being split (D-1) |
| `eventtitle.Plan.Label()` *(new)* | func | `Rule.TitleSource()` | That maps a rule to a source, not to the text a rule reads |
| `core/database/canonicalentities/canonicalentitiestest` *(new)* `SetLabel(t testing.TB, c *database.Catalog, userID, entityID []byte, label string) writes.Result` | test helper | `core/database/subjects/subjectstest` | None for this write yet |

**Builds on.** `conclusiontitle.Choose` and `conclusiontitle.Label` (S17-16); the existing `RuleLabel` wire value and Swift template.
**Deletes.** `eventtitle.Parts.Label`. `eventMatchTitle`'s label branch (D-7). The hand-written label write in `TestHandleSearchFindsOrganizations`. The precedence wording ("recorded name, then subjects, then label, then type and place, then ref") in the package doc and on `Choose` is rewritten to the two orders; the package doc's "can't title the same Event differently" becomes "titles an Event the same way within its layer: the Conclusion side and the Evidence graph each have their order".
**Next adds.** A kind titled by a generated fallback calls `conclusiontitle.Choose` first and runs its fallback on `SourceRef`, as D-2 does.

### Reach

None — no new path into existing code; an existing title rule fires for more Events.

### Scale

None — `Choose` does constant work per Event; no query, list or write changes.

### Edges

- **Assumptions.** Every caller passes one label: the summary path never has a card label, the graph path never a research label. Held by T-4 and T-5. `matchText` titles a `SourceLabel` row from `h.label` only when the matcher's title is empty (T-6). `Rule.TitleSource()` maps `RuleLabel` to `SourceLabel` whichever label fed it (unchanged; `TestRuleTitleSource`).
- **Neighbors.** The T-1 rows: recorded name over research label; research label over 1, 2 and 3 subjects; a blank research label falls through; a card label stays fifth; both labels filled read the research label (T-2).
- **Removed inputs.** A label-titled Event's search text loses its subjects' names: "James Smith" no longer finds "James's baptism?"; places, dates and type stay. This is the decided "no search change" (working-labels.md), as for a recorded-name Event today. Clearing the label restores the generated title (T-4).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — no list read from data the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/eventtitle` | `Parts{RecordedName, ResearchLabel, CardLabel, Ref, TypeKey, TypeOrigin, TypeLabel, Subjects, Place}`; `Choose` per D-2, D-5; `func (p Plan) Label() string` per D-4; package doc names both orders |
| `core/database/conclusionsummaries` | `eventTitle`: `ResearchLabel: h.Entity.Label` |
| `core/database/grapheventtitles` | `assemble`: `CardLabel: e.label` |
| `core/database/searchindex` | `eventMatchTitle`: `case eventtitle.RuleLabel: return ""` (D-7) |
| `core/database/canonicalentities/canonicalentitiestest` *(new)* | `SetLabel` per Codebase fit: `writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, …canonicalentities.SetLabel…)`, `t.Fatal` on error |

### FFI

No message or field change. `api/ffi/handlers/event_titles.go` `eventTitleProto` sets `Label: p.Label()`. Comments only in `api/proto/engine.proto`: `EventTitleRule`'s "in precedence order" becomes "one row of the naming matrix; the label row fires for the research label second or the card label fifth", and `EventTitle.label` gains `// the label that titled; empty unless rule is LABEL`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

None — no view, model or test change (D-6). `macos/App/Platform/EventTitleDisplay.swift`'s type doc comment: "so every surface titles an Event the same way" becomes "so every surface of one layer titles an Event the same way".

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Split the label in the matrix**
Files: `core/eventtitle/eventtitle.go`, `core/eventtitle/eventtitle_test.go`.
Do: D-1, D-2, D-4, D-5. Rewrite the package doc (both orders and the "within its layer" sentence in Deletes), the `Choose` comment, the `Rule` type comment ("in precedence order" becomes "one row of the matrix; `RuleLabel` fires for the research label second or the card label fifth") and `RuleLabel`'s comment ("the research label or the card label, whichever titled"): Conclusion order "recorded name, research label, generated title, ref"; graph order "recorded name, subjects, card label, type at place, type, ref". Write T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/eventtitle/` passes. The other packages do not build yet; that is STEP-2.

**STEP-2 — Each caller passes its own label**
Files: `core/database/conclusionsummaries/events.go`, `core/database/grapheventtitles/grapheventtitles.go`, `api/ffi/handlers/event_titles.go`, `api/proto/engine.proto` and its generated files (comments only), `core/database/searchindex/handles.go`, `core/database/canonicalentities/canonicalentitiestest/canonicalentitiestest.go` *(new)*, `core/search/handles_test.go`, `macos/App/Platform/EventTitleDisplay.swift` (doc comment only), and the tests T-3 to T-6 name.
Do: the Go core, FFI and macOS rows in §6 (the proto comments, then `./scripts/generate-proto.sh`); D-8's move; `eventMatchTitle`'s doc comment adds "; empty for a label title, which `matchText` fills". In `TestMatchTextLabelFollowsTitleSource` delete the `fire.Title.Parts.Label = "the fire"` line (search no longer reads it). Write T-3 to T-6.
Check: `go build ./...` and `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` pass; `rg -n 'Parts\.Label\b' --type go` finds no hit (the compiler finds the `Parts{…}` literals).

**STEP-3 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan (status), `working-labels.md` (§ Event titles: "Built in S17-19." becomes "Built in S17-19 (#N)." (#N is the draft PR [`implement-pr`](../../../../.agents/skills/implement-pr/SKILL.md) opens); the rest stays, it records the problem the PR fixed). No `macos-client-patterns.md` change: it states no Event order.
Do: per the Definition of done. Bump `VERSION`, `core/version.go`, `MARKETING_VERSION` to the next patch.
Check: `scripts/check-pr.sh` prints `check-pr: PASS` (it runs Xcode tests, so on macOS; on Linux, run the STEP-2 Go checks and report this box from a macOS run); links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-17/prs/S17-19-event-titles-research-label-first.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Title an Event by its research label before its generated title.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/eventtitle/eventtitle_test.go` `TestChoose` (rows replace the two `Label` rows; each row's `name` states its case, as the existing rows do) | research label + 1 subject → `label`; + 2 subjects → `label`; + 3 → `label`; recorded name + research label → `recorded_name`; research label "  " + 1 subject → `subject`; card label + 1 subject → `subject`; card label + type + place → `label`; both labels + 1 subject → `label` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-2.2, AC-2.3, D-2, D-5 |
| T-2 | Go | `core/eventtitle/eventtitle_test.go` `TestPlanLabel` *(new)* | every case through `eventtitle.Choose`: both labels, rule `label` → research label; card label only → card label; recorded name + research label → `""`; " Mother " research label → "Mother" | D-4, D-5 |
| T-3 | Go | `api/ffi/handlers/conclusion_summaries_test.go` `TestEventTitleProtoCarriesTheLabelThatTitled` *(new)* | `eventTitleProto(eventtitle.Choose(eventtitle.Parts{ResearchLabel: "James's baptism?", Subjects: []eventtitle.Subject{{}}}))` → rule `LABEL`, label "James's baptism?"; with a recorded name → label "" | D-4 |
| T-4 | Go | `core/database/conclusionsummaries/walks_test.go` subtest "a research label titles the event before its subjects" *(new)*, right after "each event's title rule comes from its own parts"; imports `canonicalentitiestest` | `canonicalentities.SetLabel` "James's baptism?" on `birthID` through `canonicalentitiestest.SetLabel(t, f.C, userID, birthID, …)`, then `f.events()` → rule `label`, `TitleSource()` `label`, `Title.Label()` "James's baptism?"; `SetLabel` "" → rule `subject`, leaving the shared fixture as it was | AC-1.1, AC-1.2 |
| T-5 | Go | `core/database/grapheventtitles/grapheventtitles_test.go` existing table | rows unchanged ("the subject wins over the label" stays `subject`; "the label" stays `label`), now through `CardLabel` | AC-2.2, AC-2.3 |
| T-6 | Go | `core/database/searchindex/searchindex_test.go` `TestMatchTextLabelFollowsTitleSource` (new row "a labelled event with a subject is titled by the label", its own `baptism` summary) | Event summary with entity label "James's baptism?" and `Title` = `eventtitle.Choose(eventtitle.Parts{ResearchLabel: "James's baptism?", TypeLabel: "Birth", Subjects: []eventtitle.Subject{{Name: &namevalue.Value{Form: "James"}}}})`, head label the same → title "James's baptism?", no secondary | AC-1.5, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/searchindex` and `core/search` ranking tests that fix an Event's title text, and `core/database/conclusionsummaries` tests that label an Event with subjects.

AC-2.1 has no automated test across both layers; the manual check covers it. Swift evidence for AC-1.1 is the existing `ConclusionSummaryDisplayTests` `eachSourceDrawsNameLabelOrRefForEveryKind` (D-6).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `Parts.Label` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (working-labels.md's problem record keeps it); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory (no brief; no view changes)
- [ ] Version bump: next patch in VERSION, core/version.go, MARKETING_VERSION together
- [x] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ (not gated: none)
- [ ] working-labels.md § Event titles: "Built in S17-19 (#N)."
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On the dogfood project, open the Event page of a birth titled "Birth of James Smith". Add the research label "James's baptism?". The page title, the Events list row, James's Timeline row and an omnibar search for "baptism" show "*James's baptism?*" in italic.
2. On a Source graph that promoted that Event, Promote's anchor row reads "*James's baptism?*"; the graph's card still reads "Birth of James Smith".
3. On a graph, a card with a card label and no subjects still shows its card label.
4. Clear the research label. Every surface in step 1 reads "Birth of James Smith" in roman.
5. An Event with a recorded name and a research label shows the recorded name.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A search or summaries test outside §8 fixes the old order with a labelled, subjected Event | Update its expectation to the new order and name it in the PR body; it is the behavior this PR changes |

**Stop and report if:**

- `eventtitle.Choose` or `conclusiontitle.Choose` no longer has the shape §4 states.
- A caller of `eventtitle.Choose` exists besides `conclusionsummaries.eventTitle` and `grapheventtitles.assemble` (`rg -n 'eventtitle\.Choose' --type go`, tests aside).
- T-4 fails because the Event summary keeps its old title after `SetLabel` (the summary cache does not follow a label write); fixing that is outside this plan.
- Any Swift change other than the `EventTitleDisplay` doc comment is needed to pass AC-1.1.

## 12. Open questions

None.

## 13. PR

**Title:** S17-19 — Event titles: research label first
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-19-event-titles-research-label-first.md`.
