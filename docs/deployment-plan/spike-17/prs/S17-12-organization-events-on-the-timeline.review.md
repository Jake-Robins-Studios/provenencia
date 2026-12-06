# Review — S17-12 Organization events on the Timeline (with brief S17-D7)

**Verdict:** Fits — Ready (after round-2 fixes)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- The via links moved from the date and place line (the user's pick, 2026-12-06: "where the role badges go") to a line of their own under it, one per organization (X-2, M-4). Recommendation: keep it; the line does not wrap and `PVInkLink` takes its line's width.

## Writer's own calls
- An as-of membership's sides are open, so they close at birth and death (D-2).
- ABT dates widen by the registry's `AboutUnits` when tested, as the working rule says; the Timeline still draws them as written (D-4).
- Candidates are filtered on their nodes before summaries are composed (D-5); the person's summary is read first (D-6).
- `canonicalLinks` is extracted now and `Affiliations` moves onto it (M-3).
- The Timeline budget reuses the detail read's budgets (T-6).

## Round 1

### X-1 · blocker · The plan is Blocked on an unagreed board
**Answer:** Declined — that is the gate (plan-pr § 3: a gated plan stays `Blocked — on board` until the user agrees it). Status unchanged.

### X-2 · blocker · The date-and-place line does not wrap
**Answer:** Fixed — the via links stack under the date and place line (D-10, § macOS Row, brief TV-1, TV-3); the stop condition is gone. To user as above.

### X-3 · major · Focus wiring for the via link
**Answer:** Fixed — `PVInkLink(ink: .secondary, focus: PVFieldFocus(focused, equals: link.id))` (D-10; `PVFieldFocus.init(_:equals:in:)` takes a `FocusState<String?>.Binding`). Secondary ink is the brief's choice: the link is a meta line.

### X-4 · major · `membershipWindow` leaves cases undefined
**Answer:** Fixed — D-2 rewritten on `DatingWindow` (nil and open sides take life); T-1 gains start BEF, end-only and no-birth rows.

### X-5 · major · Version bump has no step
**Answer:** Fixed — STEP-9 bumps `VERSION`, `core/version.go` and every `MARKETING_VERSION` line; header wording corrected.

### X-6 · major · Test fixtures left to the implementer
**Answer:** Fixed — STEP-4 names the `kinWorld` helpers; T-5 and T-6 give event counts and how many pass.

### X-7 · major · Own and via events' order
**Answer:** Fixed — T-2 adds a mixed-order case.

### X-8 · minor · STEP-3 hides seven changes
**Answer:** Fixed — STEP-3 is D-6 alone with existing tests green; STEP-4 adds the organization rows.

### X-9 · minor · Swift choices
**Answer:** Fixed in part — `GoStore.mapOrganizationSummary` named. `OrganizationsList.mark` exists through `ConclusionListKind` (`ConclusionListPage.swift`); `PVTitleSource.spokenText` exists (`PVTitleText.swift`); `FakeStore` serves seeded timelines and needs no change.

### X-10 · minor · Generated files
**Answer:** Fixed — STEP-6 names `api/proto/engine/` and `macos/App/Platform/Generated/engine.pb.swift`.

### X-11 · minor · DatingDays and HandleDating
**Answer:** Fixed — `DatingDays` replaced by `DatingWindow`; `EventSpanAndAge` is unchanged. Uncached ends are skipped inside `canonicalLinks`; a `HandleDating` error is returned.

### M-1 · blocker · D-4 bends "read at its widest"
**Answer:** Fixed — D-4 now follows the working rule: `AboutEnds` with `matchregistry.Default().Value.Dates.AboutUnits`. No rule bent, no doc change.

### M-2 · blocker · A second dating-to-days path
**Answer:** Fixed — `conclusionsummaries.DatingWindow` is the one dating-to-days reading for the test; `membershipWindow` composes it for the membership and the life dates and calls no `DateEnds`.

### M-3 · major · Canonical-pair walk copied
**Answer:** Fixed — `canonicalLinks` (Codebase fit, D-9); `Affiliations` moves onto it in STEP-1.

### M-4 · major · `PVFlowLayout`
**Answer:** Fixed differently — links on their own line (X-2): `PVInkLink` fills its line, so a flow layout would still give each link a line.

### M-5 · major · factsJoin between views
**Answer:** Fixed — no separator: one link per line.

### M-6 · minor · `Via` embeds summaries
**Answer:** Fixed — `Via [][]byte`, organization rows in `NewSummaries`, resolved with `RowOf` in the handler.

### M-7 · minor · Life dates as loose arguments
**Answer:** Fixed — `membershipWindow(d, me PersonSummary)`.

### M-8 · minor · Roles and via as an enum
**Answer:** Declined — `Row.roles` is read by the spoken label and existing tests; exclusivity is the engine's (D-7), and a row with both cannot be sent.

### M-9 · minor · Budget constants
**Answer:** Fixed — T-6 uses `budgetDetailCold` / `budgetDetailWarm`.

### M-10 · nit · Hop literal
**Answer:** Fixed — `vocabkey.BridgeOrganizationParticipation`.

## Round 2

### X2-1 · blocker · Own and via events have no stated merge order
**Answer:** Declined — `EventsByIDs` → `readerByKind[...].read` composes rows "in list order" (`compose.go:293`), the Events list's date order; today's Timeline already passes ids in link order and relies on it. The stop condition's wording was corrected.

### X2-2 · major · Person summary not read
**Answer:** Fixed — Edges (Removed inputs) and a T-2 case: no life dates, open sides stay open.

### X2-3 · major · `in.Nodes` counts contradict
**Answer:** Fixed — Scale: one load per organization, never per event.

### X2-4 · minor · T-3's page person
**Answer:** Fixed — Mary's Timeline, born 1905.

### X2-5 · minor · Proof of the `Affiliations` move
**Answer:** Fixed — STEP-1's check adds an `rg`.

### M2-1 · blocker · A second dating-to-days window
**Answer:** Fixed — `placedSides` holds `placeDating`'s side picks; `DatingWindow(d, aboutUnits)` is the one dating-to-days rule; `EventSpanAndAge` reads it with 0 units; units are passed in (D-4); T-7 adds the out-of-window year.

## Cost
Plan: 4,270 words at round 1, about 4,750 at the verdict (11% growth, mostly fixture and edge detail the dry runs asked for; within the 5,500 warning).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 173k |
| 1 | executability | sonnet | 136k |
| 2 | maintainability | opus | 133k |
| 2 | executability | sonnet | 117k |
