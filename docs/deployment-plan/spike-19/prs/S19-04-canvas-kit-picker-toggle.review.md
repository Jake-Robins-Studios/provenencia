# Review log — S19-04 Canvas kit: type-ahead picker and toggle

**Plan:** [`S19-04-canvas-kit-picker-toggle.md`](S19-04-canvas-kit-picker-toggle.md)

## Round 1

Maintainability: Fits with changes. Executability: Not ready.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | The list closes through its own observers, against `add-ui-component` "Every floating popup closes through `.pvPopup`" | Fixed: D-2, STEP-3 — `PVPopupWatcherView` made internal and added behind the picker with `.pvPopupList`'s options; the resign observer is gone. The skill's "one `.pvPopupList`" line is bent by the map's S19-04 scope entry (user, 2026-12-07) and listed under Rules this plan bends; STEP-10 names the AppKit route in the skill |
| M-2 | blocker | The picker copies `.pvPopupList`'s framing and speech tracking | Fixed (minimum shape): `PVPopupListPlacement.screenFrame` extracted from `Coordinator.frame()`, which calls it; `PVChangesAnnouncer` made internal and used by the picker. A full shared presenter is an Out line: with these two no copy is left, and it would re-plumb every `.pvPopupList` owner |
| M-3 | blocker | A second selector-to-highlight table; `PVTextAreaCompletionSession` missing from Codebase fit | Fixed: `PVPopupListHighlight.Move(selector:)` in `PVPopupList.swift`; `PVTextAreaCompletionSession.handle` uses it, keeping ↑/↓ only; the session is the precedent and a Codebase fit row. Home/End/Page in the text area is an Out line (not planned) |
| M-4 | major | The Spotlight landing becomes a second copy | Fixed: `PVPopupListHighlight.reset(hasQuery:…)`; `PVComboBox.resetActiveRow` and the picker call it |
| M-5 | major | The toggle restates `PVSwitch`'s sizes | Fixed: STEP-4, `PVSwitch` statics; the toggle layout reads them |
| M-6 | major | The list view reaches into the picker | Fixed: D-3, the list view takes values and reports `onHover` / `onPick` / `onScroll` in absolute rows |
| M-7 | major | Keyboard navigation read per control | Fixed: D-9, `GraphCanvasLiveContentView.keyboardNavigation`, asked by the toggle; S19-18 takes it over |
| M-8 | minor | The host's two modes | Fixed: `rootView` and `fittingSize` assert the SwiftUI init |
| M-9, X-2 | minor, blocker | The sweep check cannot pass | Fixed: STEP-1's `rg` leaves out `docs/deployment-plan/**`; the README row is renamed in STEP-1; the DoD says plans keep the name as history |
| M-10 | minor | Builds on repeats D-4; Deletes repeats D-10 | Fixed: D-4 points at Builds on; D-8 no longer lists the deletion |
| M-11 | nit | A third name for the ring margin | Fixed: the toggle layout uses `GraphCanvasFocusRing.width` |
| X-1 | minor | Gallery row misses the wrapper and `section` | Fixed: §4 Gallery row and §6 Gallery |
| X-3 | blocker | The list view cannot change `private(set)` state; slot vs row | Fixed with M-6; `hover(row:)`, `scroll(by:)` (highlight stays), `pick(row:)` on the state |
| X-4 | blocker | Picker behaviour unstated | Fixed in §6 state rules and picker view: Escape clears the field; a pick sets the query; `setQuery` and `optionsChanged`; D-6 (only ↑/↓ open a closed list, landing first); `firstVisible` for -1; `spokenLabel`; anchor `self`, shadow, the chrome rect; subtexts matched, not painted (D-12) |
| X-5 | major | `emptyLine` not `@escaping` | Fixed: `@escaping`, receives the trimmed query |
| X-6 | major | Tests cannot reach the list or fake resign key | Fixed: `listView` exposed; T-5 sends a mouse event to it; T-6 posts the notification after `mainQueueTurn()` (moved into `HostedWindow.swift`, both copies onto it); `makeCanvasPicker` returns the window; T-2 reads `childWindows` |
| X-7 | major | Mark painting needs a clip | Fixed: §6 list view, `beginClip` / `endClip` over the same `textRect` |
| X-8 | major | pbxproj conditional | Fixed: new files need no project edit (synced folders) |
| X-9 | major | Toggle details | Fixed: `init()`, view-coordinate thumb, code set silent, focus from responder overrides, disabled refuses focus, value as `NSNumber` with a Stop condition if VoiceOver reads digits |
| X-10 | minor | Gallery wiring | Fixed: captions painted by the view; the list floats over sections; 300 options in all |
| X-11 | minor | T-1 / T-2 rows; hover and scroll untested | Fixed: T-1 records the selector; T-2 via `childWindows`; T-3 `hoverAndScroll` |
| X-12 | minor | Temptations; step order (list view before picker) | Fixed: STEP-6 list view stands alone (M-6); Out lines for the text area keys and a shared presenter |

Verdict after round 1: open blockers answered; round 2 runs (round 1 had blockers).
