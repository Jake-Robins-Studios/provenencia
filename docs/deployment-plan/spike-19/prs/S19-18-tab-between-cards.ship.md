# Ship log — S19-18 Tab between cards

**Plan:** [`S19-18-tab-between-cards.md`](S19-18-tab-between-cards.md) · **Branch:** `s19-18-tab-between-cards` · **PR:** #1327
**State:** ready

## Round 0 — implement
Head `37ff92b8e`. lint PASS. Report deviations: ring is the kit's 3 pt `GraphCanvasFocusRing` (board § 6 says 2 pt; plan forbids a new kit primitive); version 0.96.1 → 0.97.0; `GraphCanvasKeysChange` shape; bridge static helpers `hasSentence`/`editsTerm`/`editsSentence`; part mapping in `EvidenceCardPart.swift`; extra model methods `cardParts(id:)`, `stepCardFocus(_:)`, `enterFocusedCard(id:)`; `KeyEffect.clearFocus` → `clearPaletteFocus`, new `KeyEffect.location`; focus fixture has a promoted variant only (bridge cases are pure `parts(for:)` checks). Not tested: AC-1.6 camera reveal (manual check 1), AC-3.3 click path (manual check).

## Round 1 — review
Gate (beside review): PASS (no perf) on `37ff92b8e`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers RUN for all four). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | Shells keep their own `selected` conditions beside `outerRingWidth(for:)`; bridge ring hard-codes −2 | Fix now → F-1 | verified: `EvidenceCardView.swift` 238, 365-369; D-12 says one `outerRingWidth` |
| MNT-2 | MNT | major | `cardFocusOrder` re-derives origins with a private helper | Fix now → F-2 | verified: `EvidenceSubjectCard.origin(for:)`/`EvidenceBridgeCard.origin(for:)` already exist |
| UX-1 | UX | minor | A click after Tab reveals (scrolls) the camera; a double-click's second click can land on another row | Fix now → F-3 | traced `pickCard` → `follow` → `.onChange(resolvedCardFocus)` → reveal. Narrows D-13's trigger to key moves: **user chose "Keys only" (2026-12-17)** |
| UX-2 | UX | minor | Navigation turned off mid-session leaves a focus that rings and takes Return | Fix now → F-4 | small, agreed by US-3 ("no change with navigation off") |
| CON-1 | CON | minor | Key-loop arrival (`becomeFirstResponder` sees `.selectingNext/Previous`) has no test | Fix now → F-5 | the plan's own stop-condition risk; test in file this PR adds to |
| CON-2 | CON | minor | "Card opened before any focus" edge untested | Fix now → F-6 | plan §6 Edges names T-4 |
| CON-3 | CON | minor | T-7 claims AC-2.7 but stops at AC-2.6 | Fix now → F-7 | test body has no save step |
| MNT-3, CON-5 | MNT, CON | minor | `onKey` doc omits Tab; feature doc puts the focus model in `Kit/` | Fix now → F-8 | stale doc in changed area |
| CON-4, UX (outside lens) | CON, UX | minor | Canvas README: "with navigation off nothing is reported" is wrong | Fix now → F-8 | `becomeFirstResponder` reports `.gained(nil)`/`.lost` |
| UX-3 | UX | nit→minor | Ring comment and Manual check 1 say 2 pt; kit ring is 3 pt | Fix now → F-8 | **user chose keep 3 pt (2026-12-17)**; text follows |
| UX (outside lens) | PRF/CON | — | `keysChanged` writes model state during a view update via `onLiveLeft` | Rejected | verifier: Refuted. `onLiveLeft` fires from `pushItems` inside `.onChange(of: cards)` (`EvidenceGraphDocument.swift:196`), not `updateNSView`; same file already writes from `.onChange`. The `viewDidMoveToWindow` path is an `@Observable` idempotent write (extra invalidation at most) |

Nits (logged): `MNT-4 · GraphCanvasFocus.swift:85-95 · follow sets itemID/itemIndex in both branches` · `MNT-5 · GraphCanvasDocumentView.swift:275-276 · compute change once` · `MNT-6 · EvidenceGraphModel+CardFocus.swift · order/parts/activated triple repeated` · `CON-6 · EvidenceGraphCardFocusTests · fixture row order Birth date then Name vs ACs`

### Fix plan 1
**F-1 — One selected-look rule per card kind** (from MNT-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardView.swift`. Skill: `add-ui-component`.
Failing test first: none reaches paint; behavior-preserving (CON verified widths unchanged).
Do: `paintSubject` and `paintBridge` take `let ring = Self.outerRingWidth(for: card)` and derive `selected` from it (bridge: `selected = ring > 0`; Subject: `selected = ring > 0` if `isLive` already gives its own shadow, else split one `showsSelectedLook(_:)` that `outerRingWidth` and both shells read). The bridge paints its ring at `insetBy(dx: -ring, dy: -ring)` with radius `PVRadius.md + ring/2` (keep today's look: today −2 and `md + 1`). Delete the copied conditions.
Check: `scripts/lint.sh` PASS; Swift tests that build the cards pass.

**F-2 — Tab order reads the cards' own origin** (from MNT-2)
Files: `EvidenceGraphModel+CardFocus.swift`.
Do: `GraphCanvasFocus.Item(id: $0.id, origin: EvidenceSubjectCard.origin(for: $0))` and the bridge equivalent; delete the private `origin(_:)`.
Check: `EvidenceGraphCardFocusTests` pass; `scripts/lint.sh` PASS.

**F-3 — Only keyboard moves reveal** (from UX-1; user decision narrows D-13)
Files: `EvidenceGraphModel+CardFocus.swift`, `EvidenceGraphModel+Selection.swift`, `EvidenceGraphDocument.swift`, the plan's Landed note.
Failing test first: `EvidenceGraphCardFocusTests` — with a focus placed by Tab, `pickCard(id:)` of another card moves `resolvedCardFocus.item` but does not bump `focusRevealRequest`; `.tab`, `.backTab`, an arrival and a deleted focused card's replacement do bump it.
Do: copy the `entry.revealRequest` precedent: a `focusRevealRequest` counter on the model, bumped by the key paths (Tab/Shift-Tab, part steps, Return entering, Escape leaving, arrival, deletion replacement). The document's `.onChange` reveals on that counter, not on every `resolvedCardFocus` change. Record in the Landed note that D-13's trigger is key moves only (user, 2026-12-17).
Check: test passes; `scripts/lint.sh` PASS.

**F-4 — Navigation off clears the focus** (from UX-2)
Files: `GraphCanvasDocumentView.swift`, `GraphCanvasFocus.swift` or `GraphCanvasKeysChange`, `EvidenceGraphModel+CardFocus.swift`.
Failing test first: `EvidenceGraphCardFocusTests` — Tab places a focus; `keysChanged` reports a gain with navigation off; `resolvedCardFocus.item == nil`, and Return on the selected card opens the Edit sheet as with no focus.
Do: carry "navigation off" in the gain (e.g. `GraphCanvasKeysChange.gained(arrival:navigation:)` or a dedicated case), set by `becomeFirstResponder` from `keyboardNavigation()` (compute `change` once — absorbs MNT-5). `keysChanged` resets `cardFocus` on a gain with navigation off. Update `keysChange` pure-mapping tests.
Check: tests pass; `scripts/lint.sh` PASS.

**F-5 — Hosted test: arrival through the key view loop** (from CON-1)
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift`. Skill: `add-swift-test`.
Do: with `keyboardNavigation = { true }`, ⌃Tab out, then `window.selectPreviousKeyView`/`selectNextKeyView` (stepping until the canvas has the keys) and expect the last/first card focused. If the window's loop cannot bring the keys back in the rig, report it rather than faking the direction.
Check: test passes.

**F-6 — Test: card opened before any focus** (from CON-2)
Files: `EvidenceGraphCardFocusTests.swift`.
Do: `aCardOpenedBeforeAnyFocusTakesTheFirstTabOnItsEdit`: select John, `.space`, `.tab` → item John, part `EvidenceSubjectCard.editActionID`.
Check: test passes.

**F-7 — Hosted test covers AC-2.7's save path** (from CON-3)
Files: `EvidenceGraphKeyRoutingHostedTests.swift`.
Do: extend `tabEntersACardAndEscapeWalksBack` or add a case using the S19-13 rig's type-and-save helpers: Return on Add property, type a property and value, save, Escape the fresh row → canvas has keys and part `addProperty`; Escape → part nil.
Check: test passes.

**F-8 — Docs and comments** (from MNT-3, CON-4, CON-5, UX outside-lens, UX-3)
Files: `GraphCanvasScrollView.swift` (`onKey` doc: Tab and Shift-Tab with navigation on), `macos/App/Features/GraphCanvas/README.md` (navigation off still reports `.gained(nil)`/`.lost`, and after F-4 clears the focus), `docs/deployment-plan/spike-19/evidence-entry-on-cards.md` (focus model lives in `GraphCanvas/` beside `GraphCanvasSelection`, not `Kit/`), `EvidenceCardView.swift` `paintFocus` comment (kit ring's 3 pt stroke), the plan's Manual check 1 ring width → 3 pt (user kept 3 pt, 2026-12-17; note in Landed note).
Check: `scripts/lint.sh` PASS.

## Round 1 — fix
Head `c9aceb626`. lint PASS; `EvidenceGraphCardFocusTests`, `EvidenceGraphKeyRoutingHostedTests`, `GraphCanvasInputTests` green. F-1 to F-8 done, except:
- F-5 partly: the backward arrival (`selectPreviousKeyView` into the canvas → last card) is hosted-tested; the forward loop never reached the canvas in the rig (12 steps), so the forward arrival stays covered by the pure `arrivalFocusesTheFirstOrLastAndKeepsAnExistingFocus` only. Not faked; noted in the test's comment.
- F-3/F-4 red step not observed (tests written, run after the fix).
Deviations: F-3 adds `GraphCanvasFocus.settle(order:)` + `settleCardFocus()` from `.onChange(of: cards)` so a deleted focused card's replacement bumps `focusRevealRequest`; `focusRevealRequest` is a plain `var`. F-4 shape: `.gained(arrival:navigation:)`, `init(direction:navigation:)`.

Orchestrator read (minors, no round 2): UX-1 **Resolved** (reveal now on `focusRevealRequest`; `pickCard`/toggle do not bump, tested). UX-2 **Resolved** (`keysChanged` resets `cardFocus` on a gain with navigation off, tested). CON-1 **Resolved** for the backward arrival; forward arrival left to the pure test (rig limit). CON-2, CON-3 **Resolved** (tests added). MNT-3, CON-4, CON-5, UX-3 **Resolved** (docs and comments).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1, MNT-2 majors). Scope `37ff92b8e...c9aceb626`.

MNT-1 **Resolved** (both shells derive `selected` from `outerRingWidth(for:)`; bridge ring paints at the width). MNT-2 **Resolved** (`origin(for:)` reused). No new findings. No Fix plan 2.

## Result
Merged `origin/main` (S19-27 plan, docs only) at `c1af1479d`. Full gate PASS (perf PASS, xcode-test, swift-warnings). Open: none · follow-ups: none · to user: UX-1 (answered: keys only) and ring width (answered: keep 3 pt), both 2026-12-17.

## Cost
Plan: 5,493 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 273k |
| 1 | SEC+PRF | opus | 71k |
| 1 | MNT | opus | 106k |
| 1 | UX | opus | 99k |
| 1 | CON | opus | 117k |
| 1 | verifier UX outside-lens | opus | 34k |
| 1 | implementer (fix) | sonnet | 128k |
| 2 | MNT | opus | 54k |
