# S20-08 — Organization lines say what they mean

**Status:** Landed in #1240 (2026-12-10)
**Spike / slice:** Spike 20 · Slice 5 — Titles, dates and typed work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: only words change, and every row keeps its layout, faces and controls)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-08-organization-lines`
**Landed:** version bumped 0.79.0 to 0.79.1 (main had moved past 0.77.3); D-9's "`hasUnsavedDecisions` stays" is superseded by the user's call (2026-12-11): `PromoteFlow` has `unsavedDecisionCount` and `unsavedLabelCount`, each gated by `manual`, and `hasUnsavedDecisions` and `Row.hasUnsavedWork` are deleted; the date, via and Promote copy shipped as three commits with all string edits in the first.
**Version bump:** patch — copy and a display rule, no new screen or RPC ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md) (read only: dates are formatted, not stored)
**Rules that bind:** `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc` (Go chose the dating; Swift never picks which key dates a period)
**Context:** audit [M4 and L13](../app-audit.md); working rule "(Batch 5) A date range with one known end says which end, on every row"; the map's [S20-08 scope entry](../deployment-plan.md#s20-08--organization-lines-say-what-they-mean); [value formatting idea](../../../ideas/value-formatting.md#two-date-formatters) (the two date formatters stay two)
**Planned:** 2026-12-10 against `main` @ `f9d9afb`
**Review:** [`S20-08-organization-lines.review.md`](S20-08-organization-lines.review.md) — Fits with changes / Ready with changes, 2 rounds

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

A membership known only to have begun in 1985 reads "1985", the same as one dated to that year, so a researcher cannot tell "joined in 1985" from "a member in 1985" (audit M4). After this PR every row that shows a period with one known end says which end: "from 1985" or "until 2015". Five organization strings that a translator cannot reorder, or that read wrong, are corrected (audit L13).

**Why now.** Audit Batch 5.

**What stays.** Each date's own form, two-sided spans, as-of lines, life spans, every layout and face (AC-1.9).

## 2. User stories

**US-1.** As a researcher, when a membership, an Event or a Place period has one known end, I read which end it is, so that "joined in 1985" and "a member in 1985" read apart.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A membership dated by a start of 1985 only (Go: `.span`, `low` 1985, `openHigh`) on the Person page's Affiliations block | its line reads "Member · from 1985" |
| AC-1.2 | A membership dated by an end of 2015 only (`.span`, `high` 2015, `openLow`) | "Member · until 2015" |
| AC-1.3 | An Event with a start date of 1849 only, on the Events list (and the Timeline, Promote and its page header, which read the same line) | the date reads "from 1849" |
| AC-1.4 | The same Event's page, Date row | the row's value line reads "from 1849"; its label stays "Date"; its provenance sheet holds the start's records |
| AC-1.5 | An Event with an end date of 1851 only, Date row and header | both read "until 1851" |
| AC-1.6 | A Place with a start date of 1834 only, Period row | "from 1834" |
| AC-1.7 | A related place (Part of) from 1867 with no end | "from 1867"; one from 1791 to 1841 still reads "1791 – 1841" |
| AC-1.8 | An Event on an Evidence graph whose Observations record only a start of 1849 | the card's date line reads "from 1849" |
| AC-1.9 | Two known ends, an occurrence, an as-of dating, a life span with a birth only | read as today: "1985–2015", "14 May 1817", "from 1985, as of 10 Feb 2015", "1790 –" |

**US-2.** As a researcher (and a translator), the organization lines read as whole sentences.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Timeline row reached through the Smith household | it reads "via the Smith household", from one string `via %@`, with the title drawn as today (italic label, mono ref) |
| AC-2.2 | The same row, VoiceOver | its tail says "via the Smith household" as today, from the same string |
| AC-2.3 | A Promote row for an organization card with no name | after its ref it reads "· no name"; the label field's spoken label is "This organization has no name. Add a research label?" |
| AC-2.4 | Promote before the rest of the graph is mapped | the hint reads "Adds a row for every other subject on this Evidence graph" (user, 2026-12-10) |
| AC-2.5 | Leave Promote with only one typed research label unsaved | the confirm reads "This discards 1 research label." |
| AC-2.6 | Leave with two rows decided and one typed label (on a third row) | "This discards 2 Promote decisions and 1 research label." |
| AC-2.7 | Leave with one row decided that also holds a typed label | "This discards 1 Promote decision and 1 research label." |

## 3. Scope

| In | Covered by |
| --- | --- |
| One-sided period rule in one function; `DateRowDisplay.span` and `PlacePeriodDisplay.span` use it | STEP-1, STEP-2, AC-1.1–1.3, 1.5–1.9 |
| Event page Date row with one side behind a span | STEP-3, AC-1.4, AC-1.5 |
| Place period rows (user, 2026-12-10) and the two Place-only dash strings deleted | STEP-2, AC-1.6, AC-1.7 |
| Timeline via line as one string | STEP-4, AC-2.1, AC-2.2 |
| Organization's "no name" and its prompt; the ref and "no name" joined by the translatable facts join | STEP-5, AC-2.3 |
| Map-rest hint says "subject" (user, 2026-12-10) | STEP-5, AC-2.4 |
| Discard copy counts decisions and research labels apart (user, 2026-12-10) | STEP-6, AC-2.5–2.7 |
| Stale translator comments | STEP-7 |

| Out | Home |
| --- | --- |
| A person's life span ("1790 –", "– 1850"): a birth and a death, not a period's ends | not planned |
| One date formatter for rows and editors | [value formatting idea](../../../ideas/value-formatting.md#two-date-formatters) |
| The whole event title rule | [event titles idea](../../../ideas/event-titles-review.md) |
| A research label read as a name by VoiceOver | [VoiceOver follow-ups idea](../../../ideas/voiceover-followups.md) |
| `CitationComposer.unsavedSummary`'s hand-joined parts (`L10n.swift`, `parts.joined(separator: ", ")`) | not planned: the composer has its own leave guard and this PR does not touch it |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Period text | `macos/App/Platform/DateRowDisplay.swift` `span(start:end:includesPhrase:precision:locale:)` | `(false, true)` and `(true, false)` arms return the bare side. Called only by `line(dating:)` (`.span` and `.asOf` both-closed) and `DateRowDisplayTests` |
| Dating line | same file, `line(dating:includesPhrase:locale:)` | `.span` ignores `openLow`/`openHigh`; `.asOf` returns a bare side when the other formats as nothing; callers: `PersonAffiliationsSection.swift` `PersonAffiliationRowModel.init`, `EventSecondaryDisplay.content` (Events list, Timeline `Row.line`, Promote `Row.date`, Event page header), `EventDetailContent.dateRow` lead, `EvidenceGraphSnapshot.dateLine` |
| Role strings | `macos/App/Platform/L10n.swift` `L10n.Dates.rowFromFormat` ("from %@"), `rowAsOfFormat`, `rowUntilFormat` ("until %@") | drawn styled by `DateRowDisplay.line(date:role:)` through `StyledFormat.attributed`; `rowAsOf(_:)` reads `rowAsOfFormat` plain through `L10n.format`, a second parser against `.cursor/rules/macos-l10n.mdc`; comments say "beside its As of dates", which D-1's new use makes false (Strings) |
| Event Date row | `macos/App/Features/Conclusions/EventDetailContent.swift` `dateRow(_:summary:locale:)` | `behind.count == 1` returns the field's own row relabeled "Date", so a start-only Event's row reads "1849" under a header that will read "from 1849" |
| Place period | `macos/App/Features/Conclusions/PlaceRelationshipRow.swift` `PlacePeriodDisplay.span(start:end:locale:)` | editor-form dates (`DateValueDisplay.string`); one side through `L10n.Conclusions.placePeriodOpen` ("%@ –") / `placePeriodUntil` ("– %@"); both through `lifeSpan`. Callers: `PlaceRelationshipRow.spanText`, `PlaceDetailContent.periodRow` |
| Via line | `macos/App/Features/Conclusions/PersonTimelineSection.swift` `PersonTimelineVia.body` | `Text(L10n.Conclusions.timelineVia)` ("via") then `PVTitleText` in an `HStack`: a translator cannot put the title first |
| Via spoken | `macos/App/Features/Conclusions/PersonTimelineContent.swift` `row(…)` | `L10n.Conclusions.timelineViaSpoken(joined)`, its own key `conclusions.timeline.viaSpoken` ("via %@") |
| Organization copy | `L10n.swift` `PrimaryKindCopy.organization` `promoteLabelMissing` ("no organization name"), `promoteLabelPrompt` ("…has no organization name…") | reads "organization" twice; `PromoteView.swift` `refLine` draws it after `Text(verbatim: " · …")`, a separator built in Swift |
| Map hint | `L10n.swift` `L10n.Promote.mapRestHint` | names four kinds by hand |
| Discard copy | `macos/App/Features/Promote/PromoteFlow.swift` `unsavedCount`, `Row.hasUnsavedWork`, `hasUnsavedDecisions` (`manual &&`); `PromoteModel.swift` `unsavedEntry` label | one count of rows decided or holding a typed label, worded "N Promote decisions" |
| Unsaved entries | `PromoteView.swift` `.pvUnsavedWork(.asked(model.unsavedEntry))`; `SourcePageModel.unsavedEntries` (one `PVUnsavedAsked` per kind of work, installed with the list form of `pvUnsavedWork` in `SourcePageView`) | Promote reports both kinds of work as one entry; the Source page shows the shape for several |
| Facts join | `L10n.swift` `L10n.DesignSystem.factsJoin(_:)` (`designSystem.factsJoin`, "%1$@ · %2$@") | its resource is inline, so a styled caller cannot reach it |
| Stale comments | `L10n.swift`: `rowSpan` ("Events list date"), `lifeSpan` ("Persons row", no `locale:`), `memberCount` ("person, event or place"), the four `openPage` ("Membership row text…": the Evidence card footer, `EvidenceCardView.swift`), `unsavedDecisions` | wrong for today's callers |
| Tests | the tests marked (updated) in §8 | pin the bare side, "1834 –", `unsavedCount` |

**Precedent.** Audit M4's Fix line: a one-sided line goes through `rowFromFormat` / `rowUntilFormat`, with no new date strings. `NamePartDecoration.format` (`NameValueDisplay.swift`) is the shape for a format drawn styled in one place and plain in another: the plain text is `String(StyledFormat.attributed(…).characters)`, so `StyledFormat` stays the one parser; call it, never parse a format by hand. The plural key `promote.unsaved.decisions` in `Localizable.xcstrings` is the shape for the new plural.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `DateRowDisplay.line(text:role:) -> RoleLine` is the one step from a formatted date to its role words, through `StyledFormat` (`.cursor/rules/macos-l10n.mdc`); `line(date:role:…)` becomes the date's formatting plus that step. `static func period(start: String, end: String, joined: (String, String) -> String) -> String` owns the one-sided rule: one side → `line(text: side, role: .from / .until).text`; both → `joined(start, end)`; neither → "". `span`, `PlacePeriodDisplay.span` and the `.asOf` arms that return a bare side call it (passing `L10n.Dates.rowSpan` as `joined`, which one empty side never reaches); the `.asOf` arms' "as of" words go through `line(text:role: .asOf).text`, and `L10n.Dates.rowAsOf(_:)` goes. | Working rule (Batch 5); one parser for each role format, one rule for an empty side | `L10n.format` on a styled format — a second parser |
| D-2 | Every caller of `line(dating:)` takes the new words; no caller flag. | The rule says "every row" | A per-caller opt-in |
| D-3 | The Event Date row with one field behind a `.span` dating keeps that field's row (badge, other values, sheet) and sets `shown.listedValues = lines(only.field, role: only.property.role, locale: locale)` before `relabeled`; `lead` is not touched. The role comes from Go's `datingProperties`. Occurrence rows are untouched. | The as-of row's one mechanism for role-worded dates: muted role word, every kept value, the line's own spoken words | Overwriting `lead` — not drawn when values are listed, and drawn unmuted; `.spanning` — drops the badge and other values |
| D-4 | `PlacePeriodDisplay` keeps its dates in editor form and its two-sided `lifeSpan` join; only its one-sided arms change, through D-1. `placePeriodOpen`, `placePeriodUntil` and their keys go (user, 2026-12-10). | The user's answer: same words, the date's form unchanged | Moving Places onto `DateRowDisplay.span` — changes every Place date's form |
| D-5 | `conclusions.timeline.via` becomes one format (Strings). The view splits it at its argument with `StyledFormat.around(_:)` and draws `PVTitleText` between the two trimmed parts; `timelineViaSpoken` formats the same resource, and `conclusions.timeline.viaSpoken` goes. | A whole format a translator can reorder; `PVTitleText` keeps its three faces and line limit | An `AttributedString` of the title — copies `PVTitleText`'s faces outside the component |
| D-6 | Organization copy reads "no name" (values in Strings; keys stay). `refLine` draws `Text(StyledFormat.attributed(L10n.DesignSystem.factsJoinFormat, [ref in the mono caption font, missing in the italic caption font]))`, muted, one line, with the separator in the body caption font passed as `literal:`; a row without `offersLabel` draws only `Text(verbatim: row.ref)` in mono, as today; `factsJoin(_:)` reads the same resource plain through `StyledFormat`. | Audit L13: one translatable middle-dot join, no separator built in Swift | Keeping `" · "` in Swift |
| D-7 | `mapRestHint` says "every other subject" (value in Strings; key stays; user, 2026-12-10). | "subject" is the page's own word ("12 subjects on this graph"); no kind list to keep | Building the list from the kinds — four new nouns, and "every other" cannot agree with a joined list in many languages |
| D-8 | `PromoteModel.unsavedEntry` becomes `unsavedEntries: [PVUnsavedAsked]`, as `SourcePageModel.unsavedEntries`: a decisions entry (dirty while `flow.manual && !flow.decidedRows.isEmpty`, label `unsavedDecisions(count: decidedRows.count)`) and a research labels entry (dirty while `flow.manual && flow.unsavedLabelCount > 0`, label `unsavedResearchLabels(count:)`). Both share today's saving, `saveFailed`, `show: {}` and `discard: { flow.manual = false }`. `PromoteView` installs them with the list form. A row with both counts in each (user, 2026-12-10). | The page's several kinds of work are several entries, the existing shape; the confirm's `L10n.list` names them | One entry with several labels — a kit change and a second shape |
| D-9 | `PromoteFlow.unsavedCount` goes; `unsavedLabelCount` counts rows `hasTypedLabel`, decisions use `decidedRows.count`; `hasUnsavedDecisions` stays `manual && rows.contains(where: \.hasUnsavedWork)`. | Discard and Done clear the work only by `manual = false` | Dropping `manual &&` — the page would read dirty after Discard |

**Rules this plan bends.** None. The Batch 5 rule's text is widened to Places in the map (user, 2026-12-10).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `DateRowDisplay.line(text:role:)` *(new)* | func | `DateRowDisplay.line(date:role:includesPhrase:locale:)` | extracted from it: the role step over a date already formatted, which `period` and Places need |
| `DateRowDisplay.period(start:end:joined:)` *(new)* | func | `DateRowDisplay.span` | `span` formats its own dates in row form; Places format in editor form. `span` becomes a caller |
| `L10n.DesignSystem.factsJoinFormat` *(new, the existing key exposed)* | resource | `factsJoin(_:)` | as `rowAsOfFormat` is exposed beside its users |
| `StyledFormat.around(_ resource:)` and `around(format:)` *(new)* → `(before: String, after: String)`, each trimmed of whitespace | func | `StyledFormat.attributed(format:_:literal:)` | `attributed` joins text; the via line needs the text either side of a view. `around` runs `attributed` with one marker argument (U+FFFC) and splits at it, so there is one parser |
| `PromoteFlow.Row.hasTypedLabel` *(new)* = `offersLabel && PVInlineDraft<String>.textDiffers(label, "")` | property | `Row.hasUnsavedWork` | the expression moves out of it; `hasUnsavedWork` becomes `decided \|\| hasTypedLabel` |
| `PromoteFlow.unsavedLabelCount` *(new)* | property | `unsavedCount` (deleted), `decidedRows` | D-9 |
| `L10n.Promote.unsavedResearchLabels(count:)` *(new)*, key `promote.unsaved.researchLabels` | key | `unsavedDecisions(count:)` | a second noun; plural shaped as `promote.unsaved.decisions` |
| `PromoteModel.unsavedEntries` *(replaces `unsavedEntry`)* | property | `SourcePageModel.unsavedEntries` | D-8 |

**Builds on.** `rowFromFormat` / `rowUntilFormat`; `StyledFormat`'s parser; `EventDetailContent.lines(_:role:locale:)`; `ReconciledValueRowModel.relabeled`; the confirm's `L10n.list`; the Source page's list of unsaved entries.
**Deletes.** `L10n.Conclusions.placePeriodOpen`, `placePeriodUntil` and keys `conclusions.place.periodOpen`, `conclusions.place.periodUntil`; key `conclusions.timeline.viaSpoken` (its function stays, on `timelineVia`); `PromoteFlow.unsavedCount`; `L10n.Dates.rowAsOf(_:)`; the `" · "` built in `refLine`.
**Next adds.** A new period row (an organization's own dates) calls `DateRowDisplay.period` or `line(dating:)`; a new kind's Promote hint needs no edit.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — each row formats one dating as today; no write, list or loop changes.

### Edges

- **Assumptions.** A `.span` with one side has the other nil (`valuecompare.DatingOf`). D-1 decides by which text is empty, so a side that formats to nothing reads as unknown (T-1).
- **Neighbors.** Both sides known, as-of lines, occurrences and life spans read as today (T-1, T-2, T-4, T-11); an as-of dating whose other side formats as nothing reads "from 1985" (T-2).
- **Removed inputs.** When a start's only record is denied, Go's dating is `.none`, so D-3 does not apply: the Date row is the start field's own row, showing its empty state, as today. After Discard on Promote, `manual` is false, so the entry is clean whatever the rows hold (T-8).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — one dating per row.

### Schema

None — no catalog change.

### Go core

None — Go already sends `openLow` / `openHigh`.

### FFI

None —.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Via link | `PVInkLink` + `PVMark` + `Text(verbatim:)` + `PVTitleText` | `PersonTimelineSection.swift` `PersonTimelineVia` | `StyledFormat.around(L10n.Conclusions.timelineVia)`; each non-empty part as `Text(verbatim:)` either side of the title; `HStack(spacing: 4)` as today |
| Date row lines | `ReconciledValueRowModel` | `EventDetailContent.dateRow` | D-3 |
| Ref and "no name" | `Text(AttributedString)` | `PromoteView.swift` `refLine` | D-6; muted ink, `.lineLimit(1)` and `.help` as today |
| Unsaved entries | `PVUnsavedAsked` ×2 | `PromoteModel.unsavedEntries`, `PromoteView` | D-8 |

Accessibility: spoken labels read the new words; the via link's stays "Open the Smith household".

### Strings

| Key | Value | Comment *(new text)* |
| --- | --- | --- |
| `dates.row.from` | "from %@" (unchanged) | "A period's known start on a row when its end is unknown, or a start beside As of dates; argument is the date. On an Event's Date row the words around the date are drawn muted." |
| `dates.row.until` | "until %@" (unchanged) | the same, for an end |
| `dates.row.span` | unchanged | "A period's two known ends on a row (an Event, a membership). Arguments are the two formatted dates. The separator is an en dash." |
| `conclusions.timeline.via` | "via %@" | "A Timeline row reached through an organization: the organization's title on screen, or every such title joined for VoiceOver" |
| `promote.label.missing.organization` | "no name" | unchanged |
| `promote.label.prompt.organization` | "This organization has no name. Add a research label?" | unchanged |
| `promote.page.mapRestHint` | "Adds a row for every other subject on this Evidence graph" | unchanged |
| `promote.unsaved.decisions` | unchanged | "Names the Promote rows with a decided target, mid-sentence; argument is how many" |
| `promote.unsaved.researchLabels` *(new)* | plural: "%arg research label" / "%arg research labels" | "Names the research labels typed on the Promote page and not yet saved, mid-sentence; argument is how many" |
| `conclusions.life.span` | unchanged | "A row's two known ends with spaces round the dash: a Person's birth and death, or a Place's period and its related places' periods. Arguments are the two formatted dates."; `lifeSpan(born:died:locale:)` gains `locale: Locale = .autoupdatingCurrent` |
| `designSystem.factsJoin` | unchanged | add: "Also joins a Promote row's ref and what its record lacks, each in its own font." |
| `conclusions.memberCount` | unchanged | "Page header: how many records (Identity Claims) this person, event, place or organization has; argument is the count" |
| `evidenceGraph.subject.openHandlePage.{person,event,place,organization}` | unchanged | "Evidence card footer, beside the record's ref, when the record has no stored name" |

Removed: `conclusions.timeline.viaSpoken`, `conclusions.place.periodOpen`, `conclusions.place.periodUntil`.

## 7. Steps

**STEP-1 — One rule for a period's known end**
Files: `macos/App/Platform/DateRowDisplay.swift`, `macos/ProvenenciaTests/DateRowDisplayTests.swift`. Skill: `add-swift-test`.
Files also: `L10n.swift`, `Localizable.xcstrings` (`rowAsOf(_:)` goes; the key stays).
Do: extract `line(text:role:)` and add `period` (D-1); `span` formats its two sides as today and returns `period(start: startText, end: endText) { L10n.Dates.rowSpan(start: $0, end: $1, locale: locale) }`; the `.asOf` arms read D-1. Update the doc comments of `span` and `line(dating:)`. Write T-1, T-2.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/DateRowDisplayTests` passes.

**STEP-2 — Places use the rule**
Files: `PlaceRelationshipRow.swift`, `L10n.swift`, `Localizable.xcstrings`, `PlaceDetailTests.swift`. Skill: `add-localized-string`.
Do: `PlacePeriodDisplay.span` computes `a` and `b` as today and returns `DateRowDisplay.period(start: a, end: b) { L10n.Conclusions.lifeSpan(born: $0, died: $1, locale: locale) }`. Add `locale: Locale = .autoupdatingCurrent` to `L10n.Conclusions.lifeSpan`, formatting through `L10n.format(resource, locale: locale, …)`. Delete the two Place functions and keys; `PlacePeriodDisplay`'s doc comment says "a Place's period" (memberships are `DateRowDisplay`'s). Update T-6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PlaceDetailTests` passes; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-3 — Memberships and Events read the rule**
Files: `EventDetailContent.swift`, `EventDetailTests.swift`, `PersonDetailTests.swift`.
Do: D-3 in `dateRow`, inside the `behind.count == 1` arm and only when `summary.dating.kind == .span`; `PVProvenanceSheetContent.Shown.listedValues`' doc comment adds that a Date row lists a span's one field by role; update its doc comment (a span with one field behind it is that field's row, its values worded by the field's role). Write T-3, T-4.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EventDetailTests -only-testing:ProvenenciaTests/PersonDetailTests` passes.

**STEP-4 — The via line is one string**
Files: `StyledFormat.swift`, `PersonTimelineSection.swift`, `L10n.swift`, `Localizable.xcstrings`, `StyledFormatTests.swift`, `PersonTimelineContentTests.swift`. Skill: `add-localized-string`.
Do: add `around` (Codebase fit); D-5 in the view and in `L10n.Conclusions`: `timelineVia` keeps its key with "via %@", `timelineViaSpoken(_:)` returns `String(StyledFormat.attributed(timelineVia, [.init(text: titles)]).characters)`. Write T-5, T-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/StyledFormatTests -only-testing:ProvenenciaTests/PersonTimelineContentTests` passes.

**STEP-5 — Promote's organization copy and hint**
Files: `L10n.swift`, `Localizable.xcstrings`, `PromoteView.swift`. Skill: `add-localized-string`.
Do: D-6, D-7 (values in both files); expose `factsJoinFormat` and move `factsJoin` and `refLine` onto it.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/L10nPluralTests` passes (`graphCopyNamesTheGraph` reads the hint).

**STEP-6 — The discard copy counts decisions and labels apart**
Files: `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteView.swift`, `L10n.swift`, `Localizable.xcstrings`, `docs/macos-client-patterns.md` ("Promote and the Source type page build theirs in `unsavedEntry`" → Promote builds its two in `unsavedEntries`), `PromoteFlowTests.swift`, `PromoteModelTests.swift`, `WorkspaceLeaveCheckTests.swift`. Skill: `add-localized-string`.
Do: D-8, D-9. The existing `PromoteModelTests` that read `model.unsavedEntry` (`unsavedEntryAfterAManualChange` and the leave, saving and Done cases) read the decisions entry, `model.unsavedEntries[0]`, with their expectations unchanged. Write T-8, T-9.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PromoteFlowTests -only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests -only-testing:ProvenenciaTests/L10nPluralTests` passes.

**STEP-7 — Translator comments**
Files: `L10n.swift`, `Localizable.xcstrings`.
Do: the comment column of **Strings**, in both files.
Check: `python3 scripts/check-localizable-xcstrings.py` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in the Xcode project, `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: bump 0.77.3 → 0.77.4 in the three version files together; the `completed.md` paragraph ends "Version 0.77.4."; the rest per the Definition of done.
Check: links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Say which end a period with one known end has.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `DateRowDisplayTests` `spanIsTheStartAndEndOrTheOneSideRecorded` (updated) | `span(1849, nil)` → "from 1849"; `span(nil, 1851)` → "until 1851"; both → "1849–1851"; neither → ""; `period(start: "", end: "2015") {…}` → "until 2015" | D-1, AC-1.9 |
| T-2 | Swift | `DateRowDisplayTests` `datingLinesKeepTheStringsEveryEventWithADateHadBefore` (updated), `anAsOfDatingSaysWhichSidesAreOpen` (extended) | `.span` low 1985 `openHigh` → "from 1985"; high 2015 `openLow` → "until 2015"; `.asOf` low 1985 (closed) with a high that formats as nothing (`CatalogDateValueInput(kind: "point")`), `openHigh` → "from 1985"; the occurrence, both-ends and existing as-of lines as today | AC-1.3, AC-1.5, AC-1.9 |
| T-3 | Swift | `PersonDetailTests` `aOneSidedMembershipSaysWhichSideItBounds` *(new)* | with the file's `affiliation(…)` helper: membership ("member", `.span` low 1985 `openHigh`) → lines `["Member · from 1985"]`; ("member", high 2015 `openLow`) → `["Member · until 2015"]`; an Event built inline as `CatalogEventSummary(entity: CatalogCanonicalEntity(id: "e1", ref: "EVT-1", subjectTypeID: "t", label: ""), title: CatalogEventTitle(rule: .ref, ref: "EVT-1"))` with the first dating → `EventSecondaryDisplay.content(…, locale: en).date == "from 1985"` | AC-1.1, AC-1.2, AC-1.3 |
| T-4 | Swift | `EventDetailTests` `aSpanWithOneSideIsThatFieldsRow` (updated), `theDateRowSkipsAPropertyWithNoRecords` (updated), `anEndOnlySpanSaysUntil` *(new)*, `aMultipleStartListsEachValueFrom` *(new)* | start 1849 only → label "Date", `shown.listedValues.map(\.text) == ["from 1849"]`, records `["start"]`, page `secondaryDate == "from 1849"`; end 1851 only (`dateField("end_date", …)`, `.span` high 1851 `openLow`) → `["until 1851"]`; a start field built with the file's `multiDateField("start_date", [(year(1849), 1), (year(1850), 1)], counts: …)` → `["from 1849", "from 1850"]`; `anOccurrenceKeepsTheDateRowWhateverElseIsRecorded` unchanged | AC-1.4, AC-1.5, D-3 |
| T-5 | Swift | `StyledFormatTests` `aFormatSplitsAroundItsArgument` *(new)* | "via %@" → ("via", ""); "%@ de" → ("", "de"); "von %1$@ aus" → ("von", "aus"); "via" → ("via", "") | D-5 |
| T-6 | Swift | `PlaceDetailTests` `periodAndRelationshipsFillFromTheSummary` (updated) | Period row lead "from 1834"; Part of `["1791 – 1841", "from 1867"]` | AC-1.6, AC-1.7, D-4 |
| T-7 | Swift | `PersonTimelineContentTests` `viaRowHasLinksAndRolesOnlyWhenSent` (extended) | `StyledFormat.around(L10n.Conclusions.timelineVia)` → ("via", ""); the row's spoken line ends "via the Smith household, St Mary's Church" (whatever join `spokenJoin` gives today, read from the code) | AC-2.1, AC-2.2 |
| T-8 | Swift | `PromoteFlowTests` `hasUnsavedDecisionsOnlyAfterAChange` (updated) | after the typed label on the decided row: `decidedRows.count == 1`, `unsavedLabelCount == 1`; with `manual = false` again, `hasUnsavedDecisions == false` | D-9, AC-2.7 |
| T-9 | Swift | `PromoteModelTests` `unsavedEntriesNameDecisionsAndLabelsApart` *(new)*; `WorkspaceLeaveCheckTests` `discardMessageNamesEveryLabel` (updated) | the dirty entries' labels: one typed label only → `["1 research label"]`; two rows decided and a label on a third → `["2 Promote decisions", "1 research label"]`; after Discard → no entry dirty. The confirm over `["2 Promote decisions", "1 research label"]` reads "This discards 2 Promote decisions and 1 research label." | AC-2.5, AC-2.6, D-8 |
| T-10 | Swift | `EvidenceGraphSnapshotTests` `anEventsDateLineFormatsTheEnginesDating` (extended) | `eventDating` `.span` low 1849 `openHigh` → `dateLine == "from 1849"` | AC-1.8 |
| T-11 | Swift | `PVPersonCardTests` (unchanged) | `years(birth: 1820, death: nil)` → "1820 –" stays | AC-1.9 |

D-6 and D-7 change only fixed copy values and are checked by manual check 5. Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphSnapshotTests`, `PromoteFlowTests` `aRowCarriesItsEventsDate`, `PersonTimelineContentTests` (Event lines); fix an expectation only where it pinned a one-sided bare date.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`placePeriodOpen`, `placePeriodUntil`, `conclusions.timeline.viaSpoken`, `unsavedCount`, "no organization name"); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none changes; `docs/macos-client-patterns.md` gets STEP-6's wording edit
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with an organization that has members, and Events and Places with dates.

1. (AC-1.1, AC-1.2) On a Person page, Affiliations: give one membership a start date of 1985 only and another an end date of 2015 only. They read "… · from 1985" and "… · until 2015". A membership with both reads "1985–2015" as before.
2. (AC-1.3–1.5, AC-1.8) On the Events list, an Event with only a start date of 1849 reads "from 1849"; open it: the header and the Date row both read "from 1849", and the Date row's sheet lists the start's records. The same Event on that person's Timeline reads "from 1849", and so does its card on an Evidence graph whose Observations record only that start.
3. (AC-1.6, AC-1.7) On a Place page with a start date and no end, the Period row reads "from …"; a related place with a start only reads "from …"; one with both ends reads as before.
4. (AC-2.1, AC-2.2) On the Timeline, a row reached through a household reads "via the … household", with a label still in italic and a ref still in mono.
5. (AC-2.3, AC-2.4) On Promote, an organization card with no name reads "· no name" after its ref; with VoiceOver, its label field says "This organization has no name. Add a research label?". The hint beside the control that adds the rest of the graph reads "Adds a row for every other subject on this Evidence graph".
6. (AC-2.5–2.7) On Promote, type a research label only and press Back: the confirm reads "This discards 1 research label." Choose two targets by hand and press Back: "This discards 2 Promote decisions and 1 research label."
7. (Fix plan 1, F-3) On a Person page, Family section, a marriage dated by its start only reads "m. from …".

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Splitting "via %@" loses the space | `around` trims; the `HStack` spacing draws the gap |

**Stop and report if:**

- `line(dating:)` or `span` has a caller not named in §4.
- A `.span` dating from Go carries both `low` and `high` with an open side, so the text, not the flag, would decide wrongly.
- `ReconciledValueRowModel.shown` is not settable from `EventDetailContent`, or `relabeled` no longer recomputes the spoken label from `shown`.
- `StyledFormat.attributed` cannot be reused for `around` without changing its output for an existing caller.
- A test outside §8 pins a one-sided bare date on a screen this plan does not name.

## 12. Open questions

None.

## 13. PR

**Title:** S20-08 — Organization lines say what they mean
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-08-organization-lines.md`.
