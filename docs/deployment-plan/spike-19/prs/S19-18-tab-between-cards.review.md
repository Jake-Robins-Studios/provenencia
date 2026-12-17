# S19-18 — review log

**Plan:** [`S19-18-tab-between-cards.md`](S19-18-tab-between-cards.md)
**Lint:** `scripts/check-plan-docs.py`: clean but for the Review line (5,119 words)

## Round 1 (2026-12-17)

**Maintainability verdict:** Reshape. **Executability verdict:** Not ready.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | "Inside a card" is a second mechanism beside `GraphCanvasSelection.activated` (raise, selected paint, Escape step) | Fixed (user, 2026-12-17) — D-4: inside is `selection.activated`; Return activates; Escape's deactivate step leaves |
| M-2 | blocker | `focusParts` is a third hand-kept list of a card's parts beside `actionTargets` and `namedActions`; S19-19 needs a fourth | Fixed (user, 2026-12-17) — D-5, STEP-3: `EvidenceCardPart` and one `parts` per kind; `actionTargets` maps it; `namedActions` in S19-19 (Out, Next adds) |
| M-3 | blocker | Reconciling on `EvidenceGraphHitRefresh.token` misses availability, membership and term-rule changes | Fixed (user, 2026-12-17) — D-11: `resolved(order:parts:activated:)` on every read; no `onChange`; T-4 Unpromote and availability cases |
| M-4 | major | "Focus" means four things (palette `EvidenceGraphFocus`, `hasFocus`, `pendingFocus`, the ring) | Fixed — D-16 renames; `EvidenceGraphModel+CardFocus.swift`, `EvidenceGraphCardFocusTests`; `pendingFocus` Out (not planned) |
| M-5 | major | STEP-8 misses doc comments, `graph-canvas-second-host.md`, `design-system-layers.md` and its rule | Fixed — STEP-9 lists the comments, the idea doc, `design-system-layers.md` and its rule |
| M-6 | minor | Select-and-follow written twice in view closures | Fixed — `pickCard(id:)`, D-7 |
| M-7 | minor | The navigation flag in two pure inits | Fixed — D-6: `GraphCanvasKey` always maps Tab; the document drops it when off; tests in `GraphCanvasInputTests` |
| M-8 | minor | The reveal re-derives the card frame by kind | Fixed — D-13 reveals from `pointer.hitTargets` |
| M-9 | nit | Two inset part rings | Declined — the targeted ring (kind ink, inset 2) and the focus ring (focus colour, inset 3) are two looks the board draws; S19-22 meets both |
| X-1 | blocker | Same as M-3 | Fixed with M-3 |
| X-2 | major | The sketch cannot keep its index; `follow` has no order | Fixed — the sketch keeps both indexes; `follow` takes the order |
| X-3 | major | Stored properties in an extension file | Fixed — STEP-4 stores them in `EvidenceGraphModel.swift` |
| X-4 | major | T-7's Tab ×2 lands on Delete (the rig's person has no rows) | Fixed — T-7 Tab ×1 |
| X-5 | major | `tabAndShiftTabLeaveTheCanvas` reads the Mac's setting | Fixed — STEP-2 pins `keyboardNavigation = { false }` in `rig()` |
| X-6 | major | No fixture source for the 3-card graph | Fixed — `EvidenceGraphFocusFixtures.swift` `focusGraphModel`, STEP-4 |
| X-7 | minor | Tab, enter and select outside `.idle` unstated | Fixed — D-8 (Tab in any mode), D-9 |
| X-8 | minor | Shift-click, empty click, marquee and focus | Fixed — D-7, AC-1.8 |
| X-9 | minor | `.part` without the keys | Fixed — § 6 `focusMark`, T-6 |
| X-10 | minor | No ⌃Tab `TestKey` | Fixed — T-7 uses the raw `pressKey` with `.control` |
| X-11 | minor | `r` differs from the shells' conditions | Fixed — `outerRingWidth(for:)`, D-12 |
| X-12 | minor | STEP-4 hides five changes | Fixed — STEP-4 to STEP-7 |
| X-13 | minor | S19-20's scope names `GraphCanvasKey(selector:)` | Moot — `GraphCanvasKey(selector:)` stays |
| X-14 | nit | Order wording reads column-first | Fixed — "row by row" |

The user chose the three recommended changes (2026-12-17); the plan was rewritten: 5,123 → 5,448 words (+6%).

## Round 2 (2026-12-17)

**Maintainability verdict:** Fits with changes. **Executability verdict:** Ready. Both accepted every round-1 answer.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-11 | blocker | `GraphCanvasFocus` in `Kit/` beside no peer; STEP-9 rewrote `design-system-layers.mdc` to fit it; the map row says "in `GraphCanvas`" | Fixed — D-1, Codebase fit, STEP-1: `GraphCanvas/GraphCanvasFocus.swift` beside `GraphCanvasSelection`; the layer-doc and rule edits left STEP-9 |
| M-12 | blocker | The "sentence edits its term" rule in both `parts` and `handleKey`'s Return | Fixed — STEP-3: `EvidenceBridgeCard.editsSentence(_:)` *(new)*, read by `parts`, the no-focus Return and the model helpers |
| X-15 | minor | STEP-7 wires `onKeysChanged` in the wrong file | Fixed — STEP-7 names `EvidenceGraphView.swift` `canvasPane` |
| X-16 | minor | First Tab lands inside a card already opened with Space | Fixed — an Edges line states it (T-4) |

**Verdict:** no open blocker after round 2; the plan is Planned. Words: 5,123 at round 1 → about 5,500 (+7%), under the 10% trim line.
