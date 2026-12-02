# Ship log — S17-04 Organizations on the Evidence graph

**Plan:** [`S17-04-organizations-on-the-graph.md`](S17-04-organizations-on-the-graph.md) · **Branch:** `s17-04-organizations-on-the-graph` · **PR:** #1110
**State:** ready

Base: `main` @ `5793cec` (planned against `72c3a5b`).

## Round 0 — implement
Head `c0f2eeec5`. Gate PASS (orchestrator run). Report deviations: Stop condition (§11, third bullet) hit and worked around: `conclusionsummariestest.Kinds` reads `vocabkeytest.Built(LayerSummaries)`; `subject_defs_test.go` placeable count 3 → 4; `CatalogSearchTests.primaryHitsReadTheirDescriptor` skips kinds with no `CatalogSearchKind` until S17-10; two `EvidenceGraphModelTests` palette tests, `makeStore` (organization type added) and `EvidenceBridgeEdgeSummaryTests.everyBridgeKindReadsItsTermFromTheSeededProperty` changed. Version 0.63.17 → 0.64.0 (main moved). Imageset path `macos/App/Resources/Assets.xcassets/Marks`. `TermMember` is a `vocabkey.BridgeTerm`. T-9 rows assert pick order. Bridges and refusal-toast change in one commit. Step 5 old catalog built from `git archive a6f2686` (worktree denied). AC-3.1/3.2 script outputs in the PR body.
User (2026-12-02): the Stop-condition test fixes are accepted; go to review. Also delete the placeable-kind count assertion in `TestGetPropertiesWorkspace` and the palette-kind assertions in `EvidenceGraphModelTests` (low value). Rides Fix plan 1 as user items.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | Unpromoted organization card offers Promote, which opens an empty Promote page | To user → known gap (user, 2026-12-02: leave until S17-07; noted in PR body) | verified: `EvidenceSubjectCard.swift:162` adds the Promote target for any unpromoted card; `evidencelayer.go:152` skips kinds with no weights, so no proposal row. Hiding the footer changes chrome the board drew; a product call |
| MNT-1 | MNT | major | Membership wording hard-codes the term Property the rule supplies | Fix now → F-1 | verified: `BridgeComposerWording.swift:42,137,151,203,215,236,250`; same-pass cleanup across the four kinds |
| MNT-2 | MNT | minor | Membership composer closures copy participation's | Fix now → F-2 | file this PR changes |
| MNT-3 | MNT | minor | `productMatrix` gains rows with no Go parity test | Fix now → F-3 | same-pass cleanup: the PR adds entries to the hand-kept list |
| MNT-4 | MNT | minor | Search test filters on what it checks | Fix now → F-4 | verified `CatalogSearchTests.swift:305` |
| MNT-5 | MNT | minor | Comment says four bridge types | Fix now → F-5 | stale comment in a file this PR changes |
| UX-1 | UX | minor | Three strings still list only person, event and place | Fix now → F-6 | copy on this PR's paths; wording is the reviewer's, listed under Calls made in review |
| CON-2 | CON | minor | Membership role paths and two-names case untested | Fix now → F-7 | tests pass `term: nil` only |
| SEC/PRF | SEC+PRF | — | No findings | — | — |

Nits (logged): `MNT-6/CON-3 · core/segmentcompare/segmentcomparetest/terms.go:12 · rewrap doc comment` · `MNT-7 · ConnectionSentenceRegistry.swift:8-11 · Slots doc lists ends by hand` · `MNT-8 · evidencelayer_test.go:50-58 · iterate connectrules.Bridges()` · `UX-2 · BridgeComposerWording.swift:208 · "Member in" vs "Member of" (plan chose roleIn)` · `UX-3 · L10n.swift:5583 · translator comments on reused keys say participation only` · `UX-4 · EvidenceGraphPalette.swift:3 · doc says Person / Event / Place`

### Fix plan 1

**F-1 — Composer wording reads the term Property from the rule** (from MNT-1)
Files: `macos/App/Features/CitationComposer/BridgeComposerWording.swift`.
Do: replace `BridgeTermContext.relationshipName(_:)` with `termName(_:)` that names the term through `PropertyTermDisplay.name(term:propertyKey:)` with `property?.key`. Use it in relationship, participation, placeRelationship and organizationMembership; delete `relationshipName` and every `SeededPropertyKey.*` literal in this file (`grep -n "SeededPropertyKey\." macos/App/Features/CitationComposer/BridgeComposerWording.swift` prints nothing, except `inverseTerm`'s relationship lookup if it needs one).
Check: `BridgeKindDescriptorTests`, `EvidenceBridgeEdgeSummaryTests` pass; scripts/check-pr.sh PASS.

**F-2 — One role-shaped listed line and reading** (from MNT-2)
Files: same. Do: after F-1, one static helper (e.g. `roleListedLine(unlabeled:)`, and its reading counterpart if the shape matches) used by participation and organizationMembership.
Check: same tests pass.

**F-3 — Swift connect-rule fixture matches Go** (from MNT-3)
Files: `api/ffi/swift_vocabulary_test.go`. Failing test first: a subtest of `TestSwiftVocabularyMatchesGo` that reads `CatalogConnectRule.productMatrix` in `macos/App/Platform/GenealogyStore.swift` (reuse `readSwiftFixturePairs`'s reading approach) and compares (from, to, bridge, disambiguation, refuse, edges) with `connectrules.All()`. Break one row locally to see it fail, then restore.
Check: test passes; scripts/check-pr.sh PASS.

**F-4 — Search test names its skip** (from MNT-4)
Files: `macos/ProvenenciaTests/CatalogSearchTests.swift:305`. Do: skip `.organization` by name with a comment that S17-10 removes it.

**F-5 — Bridge count comment** (from MNT-5)
Files: `macos/App/Platform/ConclusionVocabulary.swift:192`. Do: drop the count ("Endpoint Properties Swift names").

**F-6 — Copy that lists the kinds includes organization** (from UX-1)
Files: `macos/App/Platform/L10n.swift` (`evidenceGraph.empty.message`, `citationComposer.twoEventsBody`, `citationComposer.subjectPlaceholder`), `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: "Pick a tool above, then click the grid to place the first person, event, place or organization from this source." · "Bridge each event to a person, a place or an organization." · "Person, event, place or organization". Update any test that asserts the old values.

**F-7 — Membership role and two-names tests** (from CON-2)
Files: `macos/ProvenenciaTests/BridgeKindDescriptorTests.swift`, `macos/ProvenenciaTests/EvidenceGraphSnapshotTests.swift`.
Do: a context with a `membership_role` `member` term: `listedLine(…, true).label == Text.roleIn("Member")`, `readingSentence == "Ellen Smith was a member of Smith household"`. Add a two-`organization_name` case to `organizationCardIsNamedByItsName` (first in card row order wins).

**F-8 — Delete low-value tests** (user, 2026-12-02)
Files: `api/ffi/handlers/subject_defs_test.go` (the `placeable` count in `TestGetPropertiesWorkspace`), `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (the `paletteKinds` expectation in the prepare test, and the whole `paletteKindsFollowTheEngine` test).
Do: delete them; keep the rest of each enclosing test.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `fcb14d992`. Implementer gate PASS. F-1–F-8 done (F-1/F-2 one commit; F-2 adds `roleListedLine`, no reading helper; F-3 test proven by breaking one fixture row). Minors read by the orchestrator: MNT-2, MNT-3, MNT-4, MNT-5, UX-1, CON-2 Resolved.
Nit (logged): `F-7 · EvidenceGraphSnapshotTests.swift:556 · both name observations share id organization_name`.
Orchestrator gate at `fcb14d992`: hung 28 min in `EvidenceGraphModelTests.aDropDuringAPositionsReloadKeepsTheMovedCell` (from `1c73ec68e` on main, S18-09; not touched by this PR); killed. Likely cause: `FakeHold.untilSuspended(n)` waits for exactly n, so a third positions read suspended before the watcher registers never matches. To user.
User (2026-12-02): drop the test; the edge case is not worth covering.

**F-9 — Drop the hanging drag-during-reload test** (user, 2026-12-02)
Files: `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Do: delete `aDropDuringAPositionsReloadKeepsTheMovedCell` only. Leave the sibling `aPatchThatChangesNothingRestartsTheReadInFlight` and `FakeStore`'s `listSubjectPositionsHold` as they are.
Check: scripts/check-pr.sh PASS.

## Round 2 — review
Reviewers: MNT (only lens with a Fix-now major). Scope `c0f2eeec5...015d18707`. MNT-1 Resolved (`termName` used by all four kinds; no `SeededPropertyKey.` literal left; `roleListedLine` the one copy). No new findings.

### Fix plan 2
**F-10 — Drop the sibling held-reload test** (user, 2026-12-02)
Files: `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Do: delete `aPatchThatChangesNothingRestartsTheReadInFlight`. If `FakeStore.listSubjectPositionsHold` then has no reader left, remove it and its `wait()` call in `listSubjectPositions`.
Check: scripts/check-pr.sh PASS.

## Round 2 — fix
Head `6fda69662`. Gate PASS (orchestrator run; also PASS at `015d18707` after F-9). F-10 done; `FakeStore.listSubjectPositionsHold` removed with it (no other reader).

## Result
Gate PASS · open: none · follow-ups: none · to user: CON-1 (known gap until S17-07, user)

## Cost
Plan: 4,925 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 317k |
| 1 | CON | opus | 135k |
| 1 | MNT | opus | 116k |
| 1 | UX | opus | 97k |
| 1 | SEC+PRF | opus | 77k |
| 1 | implementer (fix 1) | sonnet | 120k |
| 1 | implementer (F-9) | sonnet | 67k |
| 2 | MNT | opus | 38k |
| 2 | implementer (fix 2) | sonnet | 68k |
| | **Total** | | **1,085k** |
