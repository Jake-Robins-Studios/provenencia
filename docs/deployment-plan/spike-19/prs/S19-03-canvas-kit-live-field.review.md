# S19-03 plan review log

Plan: [`S19-03-canvas-kit-live-field.md`](S19-03-canvas-kit-live-field.md). Reviewers per [`review-plan`](../../../../.agents/skills/review-plan/SKILL.md): maintainability (fresh context) and executability (dry run by the implementing model).

## Round 1 — 2026-12-07

Verdicts: maintainability **Fits with changes**; executability **Not ready**.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | `beginLive`/`endLive`/`liveItemID`/`onLiveEnded` made the layer a second owner of "which card is open" beside host state (`GraphCanvasSelection.activated`), synced by a callback | **Fixed** — D-2: one declarative `GraphCanvasItemLayer.live: GraphCanvasLive?` the host sets, as `preview` is; `beginLive`, `endLive`, `onLiveEnded` gone; "`live` rules" in §6; AC-1.1 to AC-1.6 rewritten |
| M-2 | blocker | `GraphCanvasLiveItemState` tracked model change and size a second time | **Fixed** — type removed; D-3 keeps `models[id]` as built and compares the held item with the existing `isEqual(to:)` (A → B → A not rebuilt, T-3 `liveABAIsNotRebuilt`); size lives only in the view; the pure rule is `GraphCanvasItemView.liveContentSize(height:built:)` (T-1) |
| M-3 | major | `pressKey` would be a third key sender; the Out line's reason did not hold; the skill exception was scoped by folder | **Fixed** — STEP-4 moves `SourcesOutlineHostedTests.press` and `ConclusionAnchorRestoreTests` onto `pressKey`; Out row removed; STEP-7 words the exception by case |
| M-4 | major | `.cursor/rules/design-system-layers.mdc` and `macos-client.mdc` still send such controls to `DesignSystem/` / SwiftUI | **Fixed** — STEP-7 adds a line to each; listed under Rules this plan bends with the map's working rule as the user's answer |
| M-5 | major | No seam between the live content's Tab order and S19-18's focus model | **Fixed** — D-9: `stops` is an ordered input the host supplies (S19-18 for a live card); Next adds and Kit README say so |
| M-6 | minor | Comments and README lines made false not all listed | **Fixed** — Deletes and STEP-2 list `GraphCanvasItem`/`GraphCanvasItemLayer` "rebuilt only when model changes", `GraphCanvasDocumentView` type doc and `syncToolTip`; GraphCanvas README holds the core live API rows, the Kit README links it |
| M-7 | minor | "Kit" and "Field" each named two things | **Fixed** — "canvas kit" vs "design system" throughout; the control is `GraphCanvasInput…` (D-14). The `Kit/` folder name is the map's working rule: **Declined** to rename |
| M-8 | minor | Debug-only gallery copy in `Text(verbatim:)` bends `add-localized-string` | **Fixed** — asked the user (2026-12-07: allow, add the rule); listed under Rules this plan bends; STEP-7 adds the row |
| M-9 | nit | Ring `width` stored though constant | **Fixed** — `static let width` |
| M-10 | nit | `pressKey` signature differed between sections | **Fixed** — one signature, STEP-4 |
| M-11 | nit | Ring strokes outside, unlike `pvFocusRing` | **Fixed** — D-10 says so; the Kit README carries it |
| M-CON | — | A grown live item's extra height had no hit target, so a click there read as `onDeselect` | **Fixed** — gallery republishes `pointer.hitTargets` from sizes on every `onItemContentSizeChange`; manual check 2 clicks the grown part; layer-derived targets stay in the second-host idea (Out) |
| X-1 | blocker | Gallery live-item host wiring left open (hit targets, same-id select, drag, edge view, caption, scroll view inputs, appearance, item paint) | **Fixed** — §6 "The live item section" specifies each |
| X-2 | blocker | `hitTest` coordinate space and bounds guard | **Fixed** — D-6 and STEP-2: convert from superview, keep the guard, call the content's `hitTest`; T-4 runs inside a `GraphCanvasNSScrollView` at 1 and 0.5 |
| X-3 | major | Layer edge cases | **Fixed** — "`live` rules" in §6 (same id, swap, unknown id, removal, when sizes report); autoresizing in STEP-1 |
| X-4 | major | Input view internals | **Fixed** — §6 macOS "The input's look": cell settings for horizontal scroll, colors, painter, padding click, `isEnabled` while focused, delegate (D-7) |
| X-5 | major | `pressKey` under-specified | **Fixed** — STEP-4: keyDown only, no first-responder change, `typeText`, characters and key codes for Return, Tab, Shift-Tab, Escape |
| X-6 | major | Live content view details | **Fixed** — STEP-5 `hitTest` and `focus(stopAt:)` guards; sizing by autoresizing (STEP-1); `autorecalculatesKeyViewLoop` is a Stop condition |
| X-7 | major | Checks the dry run could not run (Release build, GUI, key path offscreen) | **Declined** — these are the implementer's checks on macOS (`check-pr.sh` runs Xcode tests only there); the offscreen key path is T-6's first run and a Stop condition |
| X-8 | minor | App wiring | **Fixed** — `Commands` struct with `openWindow`, standard title bar, no app environment, quit behavior stated |
| X-9 | minor | Where each docs line goes | **Fixed** — STEP-7 names the spot in each file; sweep names the old phrases |
| X-10 | minor | `BuildCounter` private; draw-counting subview unnamed | **Fixed** — T-3 stays in `GraphCanvasItemLayerTests` (uses `BuildCounter`); T-4/T-8 use their own file-private item view; T-2 names `DrawCounter` |
| X-11 | minor | `isLive` had no user; accessibility children | **Fixed** — the gallery item leaves its lines out while live; a live item's own accessibility children → Out (S19-19) |

Cost: the plan grew from 5,149 to about 6,000 words answering X-1 to X-6; trimmed before round 2 (below).

## Round 2 — 2026-12-07

Executability: **Ready with changes**. No round-1 blocker open; every Current state row true.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| X-12 | major | Input section layout and who paints captions | **Fixed** — a file-private subclass paints accessibility-hidden mono captions in `textMuted`; positions given |
| X-13 | major | Gallery input strings | **Fixed** — captions label the Input section's inputs; live inputs: placeholder "Line", label "Line N" |
| X-14 | minor | Focus ring section geometry | **Fixed** — flipped 300×240, x 8, 24pt gaps |
| X-15 | minor | How the gallery gets `pointer` and `items` | **Fixed** — from the `graphCanvasPointer` / `graphCanvasItems` environment values |
| X-16 | minor | Second `Window` scene at launch | **Fixed** — declared after the workspace scene; opening at launch is a Stop condition |
| X-17 | minor | STEP-8 paths; three `MARKETING_VERSION` lines | **Fixed** |
| X-18 | nit | Tests set first responder themselves | **Fixed** — STEP-4 says so |

Maintainability: **Fits with changes**. Every round-1 answer checked against the code and holds, except "size lives only in the view", which M-12 completes.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-12 | blocker | `onItemContentSizeChange` echoed back sizes the host sets, and the gallery kept a second copy of them | **Fixed** — callback removed; the host derives a live size with `GraphCanvasItemView.liveContentSize(height:built:)`; the gallery's `sizes` became `size(of:)`; AC-1.2, AC-1.4, T-3 and Next adds updated |
| M-13 | nit | The gallery edge rebuilt `GraphCanvasEdgeGeometry.segment(fromRect:toRect:)` by hand | **Fixed** — uses `segment` |

## Verdict

Maintainability **Fits with changes**, executability **Ready with changes**, two rounds; every finding Fixed except X-7 (Declined: macOS-only checks) and the `Kit/` folder rename in M-7 (Declined: the map's working rule names it). No open blocker.

Cost: the plan grew from 5,149 words (round 1) to about 5,750, past the 10% the loop allows, almost all of it the gallery and key-sender detail the dry run asked for; trimmed once, the user accepted the overage (2026-12-07). Status Planned.
