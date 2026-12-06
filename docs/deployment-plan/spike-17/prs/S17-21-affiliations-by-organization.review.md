# S17-21 — review log

Plan: [`S17-21-affiliations-by-organization.md`](S17-21-affiliations-by-organization.md). Brief: [`S17-D11`](../design/S17-D11-affiliations-by-organization.md).
Process: [`review-plan`](../../../../.agents/skills/review-plan/SKILL.md).

## Round 1 (2026-12-06)

Lint: `check-plan-docs.py` on the plan and the brief, no errors.

Maintainability (fresh `pr-reviewer`): **Fits with changes**. Brief S17-D11 (Q1, Q3, Q5, Q6): no findings.
Executability (fresh `pr-reviewer`, implementer model): **Ready with changes**.

### M-1 · blocker · The by-organization grouping already exists in `orgEvents`
`timeline.go` `orgEvents` groups the same `[]Affiliation` by organization in first-appearance order (`orgs`, `windows`); `viaOrganizations` walks them again. S17-13 needs the same group.
**Answer:** Fixed. One `byOrganization` in `affiliations.go` (Codebase fit); `AffiliationRows` and `orgEvents` both read it, `viaOrganizations` takes the rows (Go core, D-3, Deletes); Current state, Edges, Risks and a Stop condition updated; STEP-1 owns `timeline.go`.

### M-2 · major · A lookup per capability
**Answer:** Fixed. The registry has one lookup, `rule(org) organizationRule`; the default lives in `organizationRule.Block()` (D-1, D-2, Codebase fit). T-1 splits into `TestOrganizationTypes` and `TestByOrganization`.

### M-3 · minor · `affiliationsCount` counts Households too
**Answer:** Fixed. Renamed `organizationRowsCount` (D-11, Strings, DoD sweep).

### M-4 · minor · A `showsType` Bool on the row model
**Answer:** Fixed. `init(_:descriptor:locale:)` (D-8, Codebase fit, macOS).

### M-5 · minor · `ConclusionDetailRelationshipSection` is the precedent for a block drawn per section
**Answer:** Fixed. Named in Current state, Precedent, D-10 and Codebase fit. The model stays `{ block, rows }`: the title comes from the descriptor, and `ConclusionDetailSection` carries Place-only fields.

### M-6 · minor · Decisions restate other sections
**Answer:** Fixed. D-9, D-11 trimmed to the choice; D-12 dropped (the Out row holds it); Rules this plan bends is "None."

### M-7 · nit · Organization held on the row and on each membership
**Answer:** Fixed in D-6 ("the same value from one read").

### X-1 · blocker · STEP-3's check cannot pass before STEP-5
**Answer:** Fixed. The Swift model, content and views are one step (STEP-3) with one check; STEP-2 says the Swift target builds again only when STEP-3 ends.

### X-2 · major · No Swift test command; generators may be missing
**Answer:** Fixed. STEP-3 names the `xcodebuild … -only-testing:ProvenenciaTests/PersonDetailTests` command from `add-swift-test`; STEP-2 names both generated files and stops if a generator is missing.

### X-3 · major · "per Go core / macOS" leaves choices
**Answer:** Fixed. Codebase fit and Go core now say: `Organization` from the first entry, nil for no entries, the default in `Block()`, the key conversion, the fake registry injected through unexported `affiliationRows`; macOS gives the content's `compactMap` over `allCases` and the row model's fields.

### X-4 · minor · T-2 helpers
**Answer:** Fixed. STEP-1 adds `affWorld.rows()`; T-2 builds the second role as `TestAffiliations` does.

### X-5 · minor · AC-2.6 reload untested
**Answer:** Fixed. T-2 cites `TestAffiliationsRecordInputs`, which already holds the organization's key in the inputs; the retype case re-reads.

### X-6 · minor · Header inconsistencies
**Answer:** Fixed. The plan's Review line links this log; the brief's Board line names `ab-*` and which `af-*` frames they replace. STEP-3's app check waits on the board, which the plan's Blocked status already says.

### X-7 · minor · Doc comment wording, sweep scope, completed.md format
**Answer:** Fixed. STEP-5 gives the three doc comments' wording, scopes the sweep phrase to `docs/macos-client-patterns.md`, and the paragraph follows S17-11's.

### X-8 · minor · Temptations and edges
**Answer:** Declined. An empty type line is already omitted (macOS Row); an organization with no names titles by label or ref through `OrganizationsList.titleSource`, as today (AC-1.4).

## Round 2 (2026-12-06)

Executability (fresh `pr-reviewer`): **Ready with changes**; round-1 answers hold; no new blocker.

### X-9 · minor · `MARKETING_VERSION` is on four lines
**Answer:** Fixed in STEP-4.

### X-10 · minor · T-1's researcher-term fixture
**Answer:** Fixed in T-1: `vocabkey.OriginProvenencia` vs `vocabkey.OriginUser`.

### X-11 · minor · The `macos-client-patterns.md` clause to replace
**Answer:** Fixed in STEP-5: the old and new clause quoted.

### X-12 · nit · Checks that need macOS or the board
**Answer:** Logged; the plan is Blocked on the board.

Maintainability (fresh `pr-reviewer`): **Fits**. M-1 checked against `timeline.go`: `byOrganization` yields `orgEvents`' `orgs`/`windows` pair and `viaOrganizations`' order exactly; no other caller. No new blocker.

### M-8 · minor · `PersonTimeline` does not exist
**Answer:** Fixed. §4 and Go core name `PersonEvents`, the caller.

### M-9 · nit · `byOrganization`'s rows carry a zero `Block`
**Answer:** Fixed in Codebase fit: its doc comment says only `AffiliationRows` sets it.

## Verdict

**Fits / Ready with changes**, every finding applied, 2 rounds, no open blocker, no To user item. Plan status stays `Blocked — on board S17-D11` until the board is agreed. Plan grew from 4,789 to 5,210 words (9%), under the 10% trim line.

Cost: round 1 two reviewers (~115k + ~68k tokens); round 2 two reviewers (~77k + ~53k).

## Board check (2026-12-06)

The user handed over the Person board ([N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ)), `Person Detail - Vitals`. It draws `ab-1a`, `ab-1b`, `ab-2`, `ab-3`, `ab-4` and keeps `af-4`. It agrees with the plan: Households above Affiliations, no type line on a household row, type line then membership lines on an Affiliations row, lines in date order, no fold, a block with no rows drawn nowhere. One difference: the board speaks a row's lines without the " · ", so the plan's accessibility label words each line with `spokenJoin([role, dating])` (macOS Row model, T-7). Status → Planned.
