# Keyboard regions: Tab that stays in its area

**Status:** design for [Spike 19](README.md). Raised 2026-12-05 as an idea; pulled into Spike 19 on 2026-12-07 so the Evidence graph's keyboard work and the window's regions are one model (user). PR order is the [map](deployment-plan.md). [Settled for Spike 19](#settled-for-spike-19) records the calls; the sections before it are the original analysis.

## The problem

Tab moves through the window left to right, then down, ignoring the window's major areas. With the keyboard on **Persons** in the sidebar, Tab goes to whatever control in the content pane sits at about the same height (the third row of the Person page), not to the next sidebar item. The sidebar, the toolbar (Back/Forward, breadcrumbs, omnibar) and the page are not separate places to the keyboard.

In web terms: there are no landmark regions, and Tab does not respect them.

## Why it happens (checked in the code, 2026-12-05)

- `WorkspaceView` lays the window out as one `HStack` of `WorkspaceSidebar` and `WorkspaceContent`; `WorkspaceContent` stacks `WorkspaceToolbar` over the destination. None of them is a focus section.
- With no focus sections, SwiftUI on macOS builds the key-view loop from geometry: the next stop is the nearest one to the trailing side and then below. That is exactly the "across, then down" order seen.
- The sidebar's `PVSidebarNav` groups carry `.accessibilityElement(children: .contain)` and a label, which helps VoiceOver group them, but that does nothing to Tab.
- Each sidebar item is its own Tab stop, so even inside the sidebar Tab is a long walk.

## How macOS does this (the idiomatic shape)

macOS has no single "landmark" API, but three pieces together give the same result:

1. **Focus sections for Tab order.** `.focusSection()` (macOS 13+) on a container makes Tab finish every stop inside it before leaving, and makes arrow-key/Tab moves into it land on its nearest stop rather than a geometric neighbour elsewhere. This is the direct fix for the bug: apply it to the sidebar, the toolbar and the page, and inside the page to its big parts (header, section switcher, section body, a pinned side column).
2. **A region is one stop, arrows move inside it.** The Mac convention (Finder, Mail, Xcode's navigator) is that a list or sidebar is a *single* Tab stop and arrow keys move the selection within it. Tab then hops region to region: sidebar → toolbar → page. That is closer to "landmarks" than a web page's long Tab walk, and it is what keyboard users on a Mac expect. For us: the sidebar nav becomes one focusable list (`.focusable()` plus `.onKeyPress` for ↑/↓/Return, or a `List` with selection, which does this natively), not one stop per item.
3. **Accessibility containers for VoiceOver.** `.accessibilityElement(children: .contain)` with an `accessibilityLabel` ("Navigation", "Toolbar", "Page") makes each region a named group VoiceOver can enter and leave; `.accessibilityAddTraits(.isHeader)` on page and section titles feeds the Headings rotor; a custom `.accessibilityRotor("Regions")` could list the regions directly if grouping alone is not enough.

Supporting APIs, all on our macOS 14 target:

- `resetFocus(in:)` moves nothing on macOS (S19-27); a region is entered by a `@FocusState` write to its marked entry stops (the selected sidebar item; the page's first control), one `@FocusState` per region host (or one enum, `WorkspaceRegion`), so a command can move the keyboard to a region on purpose, through `FocusClaim`.
- ⌘K jumps to the omnibar through `WorkspaceRegionCoordinator`, as a region jump does.

## Directions

- **Focus sections first.** `.focusSection()` on `WorkspaceSidebar`, `WorkspaceToolbar` and the destination host, then on the page parts that have the same problem (Person page header vs section switcher vs section body vs pinned side column). Small, no visible change, fixes the reported jump. Belongs in the kit where it can: `PVPageColumns`, `ConclusionDetailPage` and `PVListPage` apply it to their own slots so every page gets it without asking.
- **Sidebar as one stop.** `PVSidebarNav` (or the whole sidebar) takes one Tab stop with arrow-key movement and Return/Space to open, keeping today's selection and collapsed mode. The same rule probably fits other long lists that are not native tables yet.
- **A "next region" command.** A menu item and shortcut that moves the keyboard sidebar → toolbar → page → sidebar (and back with Shift). Lives in the View or Window menu so it is discoverable and VoiceOver can read it. Built like the omnibar coordinator: a `WorkspaceRegion` enum and a coordinator the commands write to. Possibly not needed at all: see "Choosing a shortcut".
- **A visible region cue.** When a region gains the keyboard by the command, show it (a brief ring on the region, or relying on the stop's own ring). Design question, so a brief.
- **Named regions for VoiceOver.** Label the three regions consistently and mark page and section titles as headers.
- **A test.** A UI test (or a focus-order unit check over the region model) that Tab from the selected sidebar item stays in the sidebar, and the region command visits regions in order.

## Choosing a shortcut (notes, 2026-12-05; undecided)

Talked through with the user; to settle when this is implemented.

**What Apple uses** (from memory, not checked against Apple's docs):

- System-wide (System Settings › Keyboard › Keyboard Shortcuts › Keyboard): ⌃F2 menu bar, ⌃F3 Dock, ⌃F4 active or next window, ⌃F5 window toolbar, ⌃F6 floating window, ⌃F7 toggles keyboard navigation (whether Tab reaches buttons), ⌃F8 status menus; ⌘` next window of the app; ⌃Tab / ⌃⇧Tab move to the next or previous control when a text view would type the Tab itself.
- Xcode, the closest match: Navigate › Move Focus to Next Area ⌥⌘`, Previous Area ⇧⌥⌘`, and ⌘J for a chooser of areas.
- Mail and other three-pane apps use plain Tab: each pane is one Tab stop, so Tab already moves pane to pane.
- ⌃F5 only reaches a real window toolbar. Ours is drawn by the app (`WorkspaceToolbar`), so it probably doesn't; check on a Mac.

**Ruled out or weak:**

- F6 / ⇧F6 (the browser and Windows convention): plain F6 is a media or brightness key on Apple keyboards unless fn is held, and ⌃F6 is taken by the system.
- ⌥⌘` (Xcode's): the user finds ⌥⌘ too generic, and their dictation software uses it.
- ⌃Tab: macOS uses it to leave a text area; changing it breaks that.
- ⌘1–⌘5: the Person page's section switcher (`PVSegmentedControl`) already uses ⌘ plus a key for each section. Also taken in the app: ⌘[ / ⌘] (Back/Forward), ⌘K (omnibar), ⌘F, ⌘N.

**Leaning:**

1. No shortcut needed for the reported problem: once each region is one Tab stop with arrow keys inside (the Mail pattern), Tab itself goes sidebar → toolbar → page. A shortcut only helps on long page forms, where Tab has many stops before it leaves.
2. If a shortcut is wanted anyway, ⌃` / ⌃⇧`: same key as ⌘` (next window), with Control, which macOS uses for focus moves. Believed free system-wide by default; check on a Mac, since some apps take it (VS Code's terminal).

Whatever the default, a command in a menu can be rebound per app in System Settings › Keyboard › Keyboard Shortcuts › App Shortcuts, so a clash with someone's own tools is fixable by them.

## Settled for Spike 19

Agreed with the user 2026-12-07.

- **All four directions are in:** focus sections, the sidebar as one stop, a "next region" command with a visible cue, and named regions for VoiceOver.
- **The "next region" key is ⌃` (⌃⇧` back),** as leaned above. It moves sidebar → toolbar → page and round, on every page, the Evidence graph included. A Next Region / Previous Region menu item carries it, so it is rebindable. The PR that ships it checks on a Mac that macOS doesn't take the key.
- **⌃` moves between regions; ⌃Tab is the system's.** ⌃` moves between the window's regions. ⌃Tab keeps its macOS meaning (the window's next view) everywhere, the graph included; nothing in the app rebinds it (the canvas only forwards it to the key view loop). On the graph, Tab itself leaves the cards after the last one, and the Graph menu's Go to items ([feature §7 keys](evidence-entry-on-cards.md#7-keyboard-and-voiceover)) jump to the add-card toolbar, the Citations control and the cards (user, 2026-12-18, replacing the ⌃Tab section move after #1342).
- **The cue is the system focus ring** on the stop the keyboard lands on, with VoiceOver announcing the region's name; nothing is drawn around the region (user, 2026-12-16).
- **The canvas is one run of Tab stops whose order is its own business.** Its cards and their parts belong to the canvas's focus model ([evidence entry §7](evidence-entry-on-cards.md#7-keyboard-and-voiceover)); it joins the window's key view loop after the toolbar and the Citations control, and Tab leaves it at either end (user, 2026-12-18).
- **The sidebar is one stop on `PVSidebarNav` as it is** (S19-25, D-1): a native `List` would redraw the rows, the selection bar and the rail.
- **The toolbar is one region** (S19-25, D-6): Back/Forward, breadcrumbs and the omnibar; ⌘K already reaches the omnibar.
- **A region is entered at its marked entry stop, nothing remembered; a region that cannot take the keyboard is passed over** (S19-27, user, 2026-12-18). The region holding the keyboard is the focused value each window region sets, an AppKit first responder counting as the page.
- **Keyboard navigation on and off** (S19-25, D-3): the sidebar container is `.focusable(interactions: .activate)`, which macOS makes a Tab stop only with Keyboard navigation on; no flag is read. Test with it on and off.

## Related

- [`macos-client-patterns.md` § 9](../../macos-client-patterns.md#9-window-widths-regular-and-wide) — `FocusKeeper` and Wide rule 5, which keep the keyboard across a width change; region sections must not break that.
- [`metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md) — the board's own focus and keyboard bugs.
- [`kit-layering.md`](../../ideas/kit-layering.md) — hand-built focus rings in the kit.
