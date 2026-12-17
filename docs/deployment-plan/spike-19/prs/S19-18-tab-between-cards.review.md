# S19-18 — review log

**Plan:** [`S19-18-tab-between-cards.md`](S19-18-tab-between-cards.md)
**Lint:** `scripts/check-plan-docs.py`: clean but for the Review line (5,119 words)

## Round 1 (2026-12-17)

**Maintainability verdict:** Reshape. **Executability verdict:** Not ready.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | "Inside a card" is a second mechanism beside `GraphCanvasSelection.activated` (raise, selected paint, Escape step) | To user — recommend: Return enters through `selection.activate(id)`; the focus holds only the part, valid while `activated == itemID`; Escape's leave is `deactivate()` |
| M-2 | blocker | `focusParts` is a third hand-kept list of a card's parts beside `actionTargets` and `namedActions`; S19-19 needs a fourth | To user — recommend: one ordered parts declaration per card kind (id, the action it runs); `actionTargets` and `focusParts` read it; `namedActions` moves onto it in S19-19 |
| M-3 | blocker | Reconciling on `EvidenceGraphHitRefresh.token` misses availability, membership and term-rule changes | To user — recommend: the pure value keeps its indexes and resolves against the current order and parts wherever it is read; no `onChange` |
| M-4 | major | "Focus" means four things (palette `EvidenceGraphFocus`, `hasFocus`, `pendingFocus`, the ring) | Pending the reshape — rename `hasFocus`/`clearFocus` to palette names; files `+CardFocus` |
| M-5 | major | STEP-8 misses doc comments, `graph-canvas-second-host.md`, `design-system-layers.md` and its rule | Pending — add to STEP-8 and the sweep |
| M-6 | minor | Select-and-follow written twice in view closures | Pending — one model `pickCard(id:)` |
| M-7 | minor | The navigation flag in two pure inits | Pending — map always; the document drops when off |
| M-8 | minor | The reveal re-derives the card frame by kind | Pending — reveal from `pointer.hitTargets` |
| M-9 | nit | Two inset part rings | Pending — log for S19-22 |
| X-1 | blocker | Same as M-3 | With M-3 |
| X-2 | major | The sketch cannot keep its index; `follow` has no order | With M-3 |
| X-3 | major | Stored properties in an extension file | Pending — `EvidenceGraphModel.swift` in STEP-4 |
| X-4 | major | T-7's Tab ×2 lands on Delete (the rig's person has no rows) | Pending — Tab ×1 |
| X-5 | major | `tabAndShiftTabLeaveTheCanvas` reads the Mac's setting | Pending — pin `keyboardNavigation` in `rig()` |
| X-6 | major | No fixture source for the 3-card graph | Pending — name a shared fixture |
| X-7 | minor | Tab, enter and select outside `.idle` unstated | Pending — one line |
| X-8 | minor | Shift-click, empty click, marquee and focus | Pending — one line |
| X-9 | minor | `.part` without the keys | Pending — needs `canvasHasKeys` too |
| X-10 | minor | No ⌃Tab `TestKey` | Pending — raw `pressKey` with `.control` |
| X-11 | minor | `r` differs from the shells' conditions | Pending — the shells expose their ring width |
| X-12 | minor | STEP-4 hides five changes | Pending — split |
| X-13 | minor | S19-20's scope names `GraphCanvasKey(selector:)` | Moot if M-7 keeps the init |
| X-14 | nit | Order wording reads column-first | Pending — "row by row" |

Reshape sent to the user before the rewrite (review-plan).
