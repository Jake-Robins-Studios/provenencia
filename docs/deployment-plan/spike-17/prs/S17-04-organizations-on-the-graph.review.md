# Review — S17-04 Organizations on the Evidence graph (and brief S17-D2)

**Verdict:** Fits — Ready with changes (round 2, after S17-18 landed and the S17-D2 board was agreed); every finding answered, no blocker open.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-1 (bridge kinds are hand-kept lists).** Answered (user, 2026-12-02): a preparatory PR first. The map gains S17-18 "Bridge kind descriptors", ahead of S17-04.
- **X-1 (the composer's generic row has no role picker, so a Membership cannot be saved).** The plan had said the generic rows save the role. That was wrong, and the user's earlier "generic copy only" answer rested on it. Answered (user, 2026-12-02): S17-04 words both bridges in the composer on participation's pattern, with no brief. The map's brief rule carries the exception; the plan's **Rules this plan bends** names it.

- **Refusal copy on the graph (raised in S17-18's review).** Answered (user, 2026-12-02): the graph's refusal toast reads the shared per-pair refusal table that S17-18 builds. S17-04 does it (D-11), since it changes the graph; OG-7 is redrawn to match.

## Writer's own calls

- Prefixes `ORG`/`COR`, `MBR`/`CMB`, `OPT`/`COP` (D-2).
- PaletteSort: organization at 3, the bridges renumbered 4–9, source 10 (D-1).
- `LayerMatch` as a fifth `Unbuilt` layer (D-6, from M-6).
- The dogfood script's shape: a gitignored Go program that lists edited seed labels and prefix collisions before it runs `subjectvocab.Install` (D-8).
- The connect sentences and the composer wording in §6 Strings, including the graph refusal body that no longer lists the allowed pairs.
- Seed descriptions for the new types and Properties.

## Round 1

### M-1 · blocker · Bridge kinds are hand-kept parallel lists
About nine switches key on a bridge kind: the sentence registry, the graph's `editDialogTitle`, and the composer's `kindChrome`, `endTitles`, `listedLine`, `readingSentence`, `termPlaceholder`, `pieces` and `ConnectionTermCopy.label`. The idea file already names the next bridge (`organization_relationship`).
**Answer:** To user → a preparatory PR. S17-18 is in the map with a scope entry. S17-04's bridge Steps add descriptor entries, and the plan is a draft until S17-18 lands.

### M-2 · blocker · Production bridge cards read the hand `productMatrix`
`EvidenceCitedPropertyMarks.extraObservations` defaults to `CatalogConnectRule.productMatrix`.
**Answer:** Fixed — folded into S17-18's scope: cards read the engine's connect rules, and `productMatrix` becomes a test fixture. S17-04's STEP-5 edits it only as a fixture.

### M-3 · major · Refusal copy lists the matrix in prose; the graph and the composer differ
**Answer:** Fixed — the graph body no longer lists allowed pairs (§6 Strings, OG-7). Composer refusals become one table keyed by pair in S17-18; S17-04 adds the organization↔place row.

### M-4 · minor · Three constants for `membership_role`
**Answer:** Fixed — only `connectrules.DisambiguationMembershipRole`; no `vocabkey` twin or `subjectvocab` mirror.

### M-5 · minor · Organization participation borrows `role` as its term Property
**Answer:** Fixed — S17-18 makes the term Property optional; location and organization participation name none (D-7).

### M-6 · minor · D-6 was a second "unbuilt" mechanism
**Answer:** Fixed — `vocabkeytest.LayerMatch` with a guard test (D-6, T-4).

### M-7 · minor · Written once / stale step
**Answer:** Fixed — the idea-file line is gone (the composer wording is now in this PR), copy lives only in §6 Strings, and the comment deletion is under **Deletes**.

### M-8 · major · OG-7 put the matrix into copy
**Answer:** Fixed — with M-3.

### M-9 · minor · Inventory row for the edit sheet is not true for bridges
**Answer:** Fixed — the row names the bridge descriptor for a bridge's edit title.

### M-10 · nit · Promoted organization footer is unreachable in S17-04
**Answer:** Fixed — OG-9 and the promoted state of `og-6` are dropped; left to S17-D3.

### X-1 · blocker · AC-1.3 cannot be met: no role picker in the composer's generic row
**Answer:** To user → composer wording in this PR (above). AC-1.3 now names the composer sentence; the composer table is in §6 Strings; T-9 covers it.

### X-2 · blocker · Term key convention
**Answer:** Fixed — `propertyTerm.membership_role.member`.

### X-3 · blocker · T-4 `TestOrganizationBindings` restated seed rows against `add-seeded-vocabulary`
**Answer:** Fixed — dropped; `TestInstallMatchesRegistry` covers AC-2.4 (T-2).

### X-4 · major · No method for an old-seed catalog
**Answer:** Fixed — STEP-6: `git worktree` at `a6f2686`, a throwaway program running `database.Create` then `subjectvocabtest.Install`, and two edited copies.

### X-5 · major · Script mechanics open
**Answer:** Fixed — D-8 gives the path, flags, output lines, exit code, what `-force` covers, and the vet and gofmt note.

### X-6 · major · Board and SVG dependency with no fallback
**Answer:** Fixed — a stop condition; the **Board** line records the links when agreed.

### X-7 · major · Choices left to the implementer
**Answer:** Fixed — every key is listed in §6 Strings with its Swift naming rule; slots in D-7; term order and descriptions in D-3; docs sections §3.12 and §3.13 and the data-model lines in STEP-7; two names → the first in card order (AC-1.7).

### X-8 · minor · D-6 test rewrite in one line
**Answer:** Fixed — with M-6: the test reads `Built(LayerMatch)`.

### X-9 · minor · Parity red between steps
**Answer:** Fixed — STEP-1's check says the parity test is red until STEP-4.

### X-10 · minor · Other loops over the kinds
**Answer:** Fixed — Reach names them, `graphalign` included, and says they skip a kind with no reader. `PromoteModelTests` and `CatalogSearchTests` run in STEP-3, beside the FakeStore update.

### X-11 · minor · `FakeStore.isConnectionFacet`
**Answer:** Declined — already an Out row.

### Brief (executability) · Inventory rows name no kit piece; the map's color wording differs from the brief
**Answer:** Fixed — kit pieces are in the inventory notes. The map's "Bridges borrow a kind's color" rule and the design-track note now say what the brief draws: neutral bridge card, spokes in endpoint ink, the type as a row.

## Round 2

Refresh: S17-18 landed (#1105); the board was agreed (user, 2026-12-02). Checked against the board: the marks (design-system imagesets), the card, palette, sheet, sentences and refusals match the plan's copy. Calls the user made at the board review (2026-12-02): the board's bridge edit sheet (subtitle, required Label) is not built, and dropping the bridge edit sheet went to `ideas/evidence-graph-followups.md`; the graph's fallback refusal uses the board's body ("Pick a different second subject, or press esc to cancel."), the composer keeps its own. The board's `ORG-5HS2K` on unpromoted cards is sample data: AC-1.2 reads the candidate `COR-` prefix.

### X-R2-1 · blocker · STEP-4's check needed STEP-5's `productMatrix` rows
**Answer:** Fixed — the fixture rows moved into STEP-4; the steps renumbered.

### X-R2-2 · blocker · The script could not read unexported seed rows
**Answer:** Fixed — D-8 compares against a scratch catalog built with `database.Create` and `subjectvocabtest.Install`.

### X-R2-3 · blocker · The prefix check flagged the seeded rows on the second run
**Answer:** Fixed — D-8 skips the three seeded types; rows only the registry has are not findings.

### X-R2-4 · major · An existing test reads a deleted resource
**Answer:** Fixed — T-11 replaces the assert in `personPlaceConnectToastsAndKeepsOrigin`.

### X-R2-5 · minor · Open choices
**Answer:** Fixed — no-role reading sentence is nil; the bridge seed rows name their presentation; `pairOrganizationEvent` is one string; argument labels follow the siblings; STEP-4 names the `PropertyTerm.resource` case. Stale line pointer and version base corrected.

### M-R2 (below blocker, taken)
- `copyKeepsTodaysResources` gains two rows (T-9).
- Membership string keys carry `organization` (`organizationMembershipMember`, `bridgeKindOrganizationMembership`), keeping the bare word "membership" for handle membership.

### M-R2 (logged, not taken)
- `organizationPlaceTitle`/`Body` live under `CitationComposer` and are read by the graph too, as `personPlaceTitle` already is.

## Cost

Plan: 4,465 words at round 1; see check-plan-docs at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 179k |
| 1 | executability | sonnet | 250k |
| 2 | maintainability | opus | 157k |
| 2 | executability | sonnet | 199k |
