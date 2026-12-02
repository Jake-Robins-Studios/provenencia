# Ship log — S17-18 Bridge kind descriptors

**Plan:** [`S17-18-bridge-kind-descriptors.md`](S17-18-bridge-kind-descriptors.md) · **Branch:** `s17-18-bridge-kind-descriptors` · **PR:** #1105
**State:** ready

Base: `main` @ `93c628c` (planned against `a6f2686`).

## Round 0 — implement
Head `065c19a0f`. Gate PASS (orchestrator run). Report deviations: version 0.63.14 → 0.63.15 (main already at 0.63.14); `Piece` stays in `CitationBridgeSentence`; no-rule person/place pair now reads person/place refusal copy via `match` (D-7); `reasonRole` keeps an unused `kind:` param per D-3; `connectionTermNotChosen` kept (still read by composer authoring); `EvidenceGraphPlacedBridge.rule` is `let` (16 test sites pass `rule:`); `rowsAreUnique` iterates kind descriptors, two registry tests removed; landing docs in final commit.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). SEC+PRF: no findings. UX: no findings (one nit).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-2 | MNT | major | Generic-kind pick-order exception written twice (`BridgeEnds.init`, `pendingSentence`) | Fix now → F-1 | verified: `BridgeComposerWording.swift:17-19` guard and `ConnectEndpointBinding.swift:74` ternary each decide it; D-5 asks for one orientation rule |
| CON-1 | CON | major | No test of reversed-pick reading sentence or location/participation listed lines (AC-1.2) | Fix now → F-2 | verified: `rg 'siteOfWord\|atWord' macos/ProvenenciaTests` empty; plan's named risk |
| CON-3 | CON | minor | No-rule pair: no test; person+place and two events now read their own refusal with rules unloaded | Fix now → F-3 | behavior follows D-7 (`match`, no-rule branch goes); pin it in a test and add two events to the Landed note |
| CON-2 | CON | minor | Cold-rules conflict assert passes vacuously | Fix now → F-4 | verified: fixture rows all `valueText: "x"`, single row per key |
| MNT-3 | MNT | minor | Ready bridge's wording split between `readyBridge` and `CitationBridgeSentence` | Fix now → F-5 | small, agreed by D-6 ("box builds `BridgeEnds` only in a ready state"); files this PR adds |
| MNT-4 | MNT | minor | `ConnectRefusalCopy.Row.kinds` restates `Set(order)` | Fix now → F-6 | verified: every row writes both; S17-04 adds a row |
| UX-1 | UX | nit (stale comment) | Translator comments on `bridgeKindOther`, `bridgeEndsReading` describe only the composer | Fix now → F-7 | stale comment in a file this PR changes |
| MNT-1, CON-4 | MNT, CON | minor (re-rated from major: dead parameter, no behavior) | `reasonRole(kind:term:)` no longer reads `kind` | To user | D-3 names the `kind:` signature; dropping it contradicts the Decision's letter. Recommend drop. Does not block |
| CON (outside lens → MNT) | MNT | — | `isEdge` / `propertyOptions` filter rules by hand beside `CatalogConnectRule.bridge` | Rejected | not the same shape: both union every non-refused rule of a type; `bridge` returns the first |

Nits (logged): `CON-5 · EvidenceBridgeEdgeSummaryTests.swift:279 · expected[kind]! force-unwraps a String??` · `MNT-5 · BridgeComposerWording.swift:500 · relationshipName reads nothing from the context` · `MNT-6 · ConnectRefusalCopy.swift:21 · Catalog/Connect table reads L10n.CitationComposer rows; move when S17-04 makes the graph a reader`

### Fix plan 1
**F-1 — One home for the generic-kind pick-order exception** (from MNT-2)
Files: `macos/App/Features/Catalog/Connect/ConnectEndpointBinding.swift`, `macos/App/Features/CitationComposer/BridgeComposerWording.swift`.
Failing test first: none reaches it new (behavior unchanged); `BridgeKindDescriptorTests.unknownBridgeReadsGeneric` and `composerOrientsLikeTheSave` must stay green.
Do: add one function on `ConnectEndpointBinding` (e.g. `readingOrder(rule:fromID:fromTypeKey:fromLabel:toID:toTypeKey:toLabel:)`) that returns the two ends in reading order: `bind`'s order for a rule whose `bridgeTypeKey` has an `EvidenceBridgeKind`, pick order for one that has none, nil when `bind` is nil. `pendingSentence` and `BridgeEnds.init` both call it; delete the guard in `BridgeEnds.init` and the ternary in `pendingSentence`. `BridgeEnds` keeps its existing nil/self-loop fallback to pick order.
Check: `rg -n 'EvidenceBridgeKind\(rawValue: rule.bridgeTypeKey\)' macos/App/Features/CitationComposer macos/App/Features/Catalog/Connect/ConnectEndpointBinding.swift` prints only the new function's line (plus `pendingSentence`'s `kind` for the sentence entry); tests pass; scripts/check-pr.sh PASS.

**F-2 — Pin reversed-pick reading and listed lines** (from CON-1)
Files: `macos/ProvenenciaTests/BridgeKindDescriptorTests.swift`.
Do: next to `composerOrientsLikeTheSave`, add (a) location picked place first: `.reading` equals `ConnectionSentenceRegistry.sentence(kind: .location, endpointA: event, endpointB: place, term: nil)`; `listedLine` viewing the place reads `atWord` + event... as main's location arm did (viewing event → `atWord`, place; viewing place → `siteOfWord`, event); (b) participation picked event first with a role term: `.reading` puts the person first; `CitationComposerAuthoring.groups` on a saved row whose `fromSubjectID` is the event still gives the person the `roleIn(...)` line. Expected values come from `main`'s arms, not today's closures.
Check: tests pass; scripts/check-pr.sh PASS.

**F-3 — Pin the no-rule refusal and record it** (from CON-3)
Files: `macos/ProvenenciaTests/BridgeKindDescriptorTests.swift`, the plan's Landed note.
Do: add a `rules: []` case to `refusalsKeepTodaysCopy`: person + event → `refusedPair*`; person + place → `personPlace*`; two events → `twoEvents*`. Behavior stays as D-7 built it. In the Landed note, extend the person+place line to name two events too.
Check: tests pass; scripts/check-pr.sh PASS.

**F-4 — Make the cold-rules conflict assertion bite** (from CON-2)
Files: `macos/ProvenenciaTests/EvidenceGraphSnapshotTests.swift` (`bridgesReadTheirRule`).
Failing test first: the new assert must fail if the `guard let sentence = placed.rule?…` early return in `EvidenceCitedPropertyMarks.extraObservations(of:)` is removed (check by hand, then restore).
Do: give the location bridge two conflicting single-cardinality extra Observations; assert `graphHasConflict` is true with `productMatrix` and false with `rules: []`.
Check: tests pass; scripts/check-pr.sh PASS.

**F-5 — The ready bridge carries its wording** (from MNT-3)
Files: `macos/App/Features/CitationComposer/CitationComposerAuthoring.swift`, `CitationComposerAuthoringBox.swift`.
Do: `readyBridge` fills `termPlaceholder` and the unnumbered pieces (or `ends`) on `CitationReadyBridge`; `CitationBridgeSentence` reads them and only numbers the slots in `sentence(_:)`. No second descriptor lookup or `BridgeEnds` in the view. Keep D-6: a missing subject gives no ready bridge.
Check: `rg -n 'BridgeEnds\(|descriptor' macos/App/Features/CitationComposer/CitationComposerAuthoringBox.swift` prints nothing in `CitationBridgeSentence`; T-5, T-7 pass; scripts/check-pr.sh PASS.

**F-6 — `Row.kinds` derives from `order`** (from MNT-4)
Files: `macos/App/Features/Catalog/Connect/ConnectRefusalCopy.swift`.
Do: keep `order`; make `kinds` a computed `Set(order)`; drop it from each row literal.
Check: `refusalsKeepTodaysCopy` passes; scripts/check-pr.sh PASS.

**F-7 — Widen two translator comments** (from UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings` (wherever the comment lives).
Do: `citationComposer.bridgeKindOther` and `citationComposer.bridgeEndsReading` comments say they are also the connect phrase and sentence for a bridge type the app has no wording for, including Connect's pending title. No key or value changes.
Check: scripts/check-pr.sh PASS (localizable, localizable-built).

## Round 1 — fix
Head `568fc59a9`. Gate PASS (orchestrator run). F-1 to F-7 done. Deviations: F-1 `readingOrder` returns `(first: End, second: End)?` with a new `End {id, label}`; F-5 `CitationBridgeSentence` drops `subjectA`/`subjectB` (nothing else read them), `Piece` is `Equatable`; F-4 by-hand check: removing the guard fails `bridgesReadTheirRule` at `EvidenceGraphSnapshotTests.swift:340`.
UX-1 (F-7): Resolved — orchestrator read `1c02242d3`; both comments now name Connect's pending title.

## Round 2 — review
Reviewers: CON (CON-1 major), MNT (MNT-2 major). Scope: `065c19a0f...568fc59a9`. UX and SEC+PRF not sent: no Fix-now blocker or major.

CON-1: Resolved (`reversedPicksReadAndListLikeMain`, values checked against `main`'s arms). MNT-2: Resolved (`ConnectEndpointBinding.readingOrder` is the only home). No new findings from either lens.
Orchestrator read the remaining minors: MNT-3 Resolved (`CitationReadyBridge` carries `pieces`, `termPlaceholder`), MNT-4 Resolved (`kinds` = `Set(order)`), CON-2, CON-3 Resolved (confirmed by CON round 2).

## Finish
Merged `origin/main` (`371a569d4`, docs only) → head `c19bac3d4`. Gate PASS.

## Result
Gate PASS · open: none · follow-ups: none · to user: MNT-1/CON-4 answered (user, 2026-12-02: drop it)

## User round 1 — quick fix
Batch: MNT-1/CON-4, the To user item (user, 2026-12-02: "Yes, drop it"). Path: quick fix (orchestrator).

| ID | Note | Decision |
| --- | --- | --- |
| MNT-1, CON-4 | Drop `reasonRole`'s unused `kind:` | Fixed in `98dbbce09`; plan Landed note records the D-3 difference |

Gate PASS at `98dbbce09`.

## Cost
Plan: 3,399 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 251k |
| 1 | CON | opus | 111k |
| 1 | MNT | opus | 98k |
| 1 | UX | opus | 94k |
| 1 | SEC+PRF | opus | 77k |
| 1 | implementer (fix) | sonnet | 114k |
| 2 | CON | opus | 45k |
| 2 | MNT | opus | 37k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **828k** |
