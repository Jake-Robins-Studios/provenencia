# S20-D8 — The Back / Forward menu's rows as layered crumbs

**Kind:** Claude Design board (**enhancement** of the workspace toolbar's Back / Forward menu: change the menu's width and how each row draws its label; the toolbar, its breadcrumb, its omnibar and every page are unchanged)
**Spike:** Provenencia Spike 20, Batch 22 — History rows read as layered crumbs
**View:** the Back / Forward history menu (the list that opens from a long press or a right-click on Back or Forward)
**Implements later as:** PR **S20-42**
**Board:** agreed 2026-12-17. The [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), page "History"
**Review:** with the plan, in [`../prs/S20-42-history-rows-layered-crumbs.review.md`](../prs/S20-42-history-rows-layered-crumbs.review.md)
**Depends on:** —
**Related:** Batch 22's working rules in [`../deployment-plan.md`](../deployment-plan.md#batch-22--history-rows-read-as-layered-crumbs); S20-D9 (the toolbar's breadcrumb, which iterates on this board's crumbs and gates S20-43); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Design system layers:** [`docs/design-system-layers.md`](../../../design-system-layers.md)
**Skill:** [`add-design-brief`](../../../../.agents/skills/add-design-brief/SKILL.md); [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)

Paste this entire document into Claude Design as the requirements for one board. This file is the whole prompt.

### Claude Design — do this first (in order)

Work **in place** on this board. Do not fork a parallel copy of the surface.
- **Rethink** (this brief says replace): throw away the old frames. Do not keep a before/after to ship.
- **Enhancement**: add to the existing frames. Do not start a second composer / graph / page.

1. **Clear this board’s local design-system cache.** Claude Design keeps a stale pack; drawing against it invents local copies of kit controls.
2. **Delete this board’s reference** to the design-system bundle.
3. **Pull a fresh copy** of the Provenencia design system from the main project. Do not continue until the fetched kit lists current components. If the kit looks stale or empty, delete the cache and refetch. Do **not** draw a replacement kit locally.
4. **Compose from that kit.** Instance existing components. Reach for a **bespoke / local** control only when the use is truly this domain. One call site is not a new design-system primitive.

**Reach for (kit).** Instance these first. The **UI building-block inventory** later in this brief names the snowflakes and which kit piece each situation should use.

| Situation | Use |
| --- | --- |
| Labeled value, textarea, or trailing control | Field + TextArea / Input |
| Primary / secondary / ghost action | Button; icon-only → IconButton |
| Choose one from a short list | Select |
| Searchable pick | ComboBox |
| Warning, error, or inline hint | Callout |
| Page- or pane-level empty | EmptyState |
| Confirm replace or destroy | Confirm (`item:` snapshot, not a Bool) |
| Resource delete with inbound check | DeleteImpact recipe (S8-D9 / **S8-13**) — confirm if allowed, notice if blocked |
| Short create / edit form | FormDialog |
| Status / count / polarity mark | Badge; compact token → Chip |
| Cover or file thumb | Thumbnail |
| Grouping / raised or sunken row | Card |
| Section title | SectionHeader |
| Transient after-save notice | Toast |
| Native menu of actions | ContextMenu |
| Record or detail page at Regular and Wide | Page columns |
| Choose one of a few options inline | Segmented control (ChipGroup segmented) |

Do **not** invent a local Field, Button, Card, Select, Callout, or Confirm.

### Two widths — draw both

The window opens at 1366 × 900pt but is often stretched across a large monitor.
Every view has two width classes, measured on the view's own pane (the window
minus the sidebar), not the screen. A view with a side pane (an inspector, a detail
pane) plans that pane inside its Wide frame:

- **Regular** — pane below 1600pt. Draw the pane at 1102 × 900 (the default 1366pt window minus the open sidebar).
- **Wide** — pane 1600pt and up. Draw the pane at 2296 × 1440 (a 2560pt window minus the sidebar).

Draw only the view's own pane. Do not draw the app's sidebar, its navigation items or the window's title bar: they are not part of the board. A frame that needs the toolbar (breadcrumbs, Back and Forward) says so in the brief, and draws only the toolbar above the pane.

Rules for Wide:

1. **The extra space does a job.** Show more at once: a second column of supporting content, the detail beside its list, more grid or table columns, an inspector docked open. If the view truly has nothing to add, center its content. Content jammed to one side with empty space beside it is never the Wide design.
2. **Readable things keep their measure.** Prose, forms and the primary column keep their Regular maximum widths, unless the section opts into Page columns' full-width mode (`primaryFill`: at Wide, with no secondary, the primary fills the pane between the gutters and the header keeps its band; with `fillSplitSideMax` the primary and the band are the main-and-side group the page lays out inside it, as the Source page does); its text still keeps its measure. Wide adds columns; it does not stretch text or fields.
3. **Fill the width only with something useful.** A list, table, grid or canvas takes the extra width when Wide has more to show in it: more columns, more cards, the detail beside the list. When it has nothing more to show, it keeps a maximum width (1600pt of content for a list) and is centered, with the page gutters outside it. Empty space stretched between a row's columns is never the Wide design. Cards keep their size and add columns.
4. **Same content, same actions.** Width changes arrangement only. Anything in the Wide second column is stacked below, in an inspector, or behind a disclosure at Regular.
5. **Crossing the line keeps state.** Selection, scroll position, focus and unsaved edits survive a resize across 1600.
6. **Past every column's maximum, center the group.** Page gutters are never narrower than at Regular; they take what is left.

Draw the **Regular** and **Wide** frame of each view side by side, using the same kit pieces in both.

This brief is an **enhancement**: draw the menu over the existing toolbar frames, with the toolbar as it is today.

## 1. Objective

The Back and Forward buttons each open a menu of the places behind or ahead of the researcher. Today a row shows the section's icon and name in muted text, then one bold white label that joins the rest of the place ("1881 Census of England · Default · Citations", "Ada Robins · Timeline"), cut at its end. A long Source title cuts away the graph and the page, and a long person's name cuts away the section, so rows read the same. This board makes each row a trail of crumbs, the same crumbs the toolbar's breadcrumb shows, each cut on its own, and makes the menu wider.

**What stays.** The menu's place under the button, its highlight, its keyboard use, its height and scrolling, the ref at the row's right end, and every row's one-line height.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| A row is one place in history | Sources list; a Source page; an Evidence graph; its Citations page; its Promote page; a Person, Event, Place or Organization page and its open section (Vitals, Family, Timeline, Gallery, Sources); Source types; Metadata fields; Properties |
| Its crumbs | The section (Sources, People, Events, Places, Organizations, Source types, Metadata fields, Properties), then the place's layers in order. A graph's Citations page: Sources › Source › graph › Citations. A graph's Promote page: Sources › Source › graph › Promote ORG-7K2Q9 (or Promote all). A person's section: People › Ada Robins › Timeline |
| The section crumb | Keeps today's look: its icon and its name in muted text. A row that is the section alone ("Sources") is that crumb alone, as today |
| The crumbs between | Muted, as the section's name is. No icon, except an Evidence graph's |
| The last crumb | The row's only bold white text (today's leaf style) |
| An Evidence graph's crumb | Shows the graph icon (three linked dots, the one the Sources list's graph count and Promote's "Map the rest" use) before its name, muted or white as its place in the row says |
| The ref | The place's short ref (`SRC-4F8K2`, `PER-9M3XT`) stays at the row's right end, small and faint, as today |
| A Source page | Its crumb reads the Source's title, as the menu does today; the ref names it at the right |
| How long names get | A Source title of 120 characters ("Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837"); a graph name of 80; a person's name of 60 |

### 2.1 Copy

No new copy. The crumbs read the names the app already shows. The separator is `›`, as today.

### 2.2 What this board is not

- The toolbar's breadcrumb beside Back and Forward (S20-D9).
- Two-line rows, or the leaf first: refused (user, 2026-12-17).
- A new kind of menu, a search field in the menu, or grouping rows by section.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-42** | HM-1 to HM-8, HM-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| HM-1 | **Wider menu.** The menu is up to 800 pt wide (today 600 pt). On a window too narrow for 800 pt beside the button it narrows to the room it has, as today. |
| HM-2 | **A row is a trail of crumbs.** Section icon and name, then each crumb after a `›`, on one line, then the ref at the right end. |
| HM-3 | **Only the last crumb is bold white.** The section, the `›`s and the crumbs between read muted (the section name's style); the last crumb after the section takes today's leaf style. A row that is the section alone stays muted, as today. |
| HM-4 | **An Evidence graph's crumb shows the graph icon** before its name, the size of the section's icon, in the colour of the crumb's text. |
| HM-5 | **Each crumb has a maximum width** of about 45 characters of its text (about 280 pt: the board sets the number). A longer crumb is cut at its end with an ellipsis; a pointer resting on it shows its full text. |
| HM-6 | **A squeezed row shares its room fairly.** When the crumbs still do not fit: the last crumb keeps its width (up to its maximum) first; the crumbs before it share the rest, a crumb narrower than an even share keeping its width and the others splitting what is left evenly. The section and the `›`s are never cut. |
| HM-7 | **A record's section is its own crumb.** People › Ada Robins › Timeline and People › Ada Robins › Family read apart however long the name is. |
| HM-8 | **Unchanged otherwise.** Highlight, keyboard, row height, padding, the ref's style and the menu's scrolling are as today. |
| HM-W1 | **Wide.** The menu is the same at Wide: it is a popup under the button, up to 800 pt at both widths. Nothing moves. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Back / Forward menu | Up to 800 pt under the button | The same | Nothing: the menu does not grow with the pane past 800 pt |

---

## 5. Suggested frames

Draw the toolbar above the pane (Back, Forward, the breadcrumb, the omnibar) as today, with the Back menu open under Back. Draw only the toolbar and the pane's top; the pane's content behind the menu can be a plain page.

**Data** (invent every record). The Back menu's rows, newest first:

1. Citations page: Sources › Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837 › [graph icon] Baptisms, page 214: Ada Robins and her three younger siblings › Citations — `SRC-4F8K2`
2. The same graph: Sources › Register of Baptisms, Marriages and Burials… › [graph icon] Baptisms, page 214: Ada Robins… (the graph is the last crumb: bold white) — `SRC-4F8K2`
3. Promote page: Sources › 1881 Census of England and Wales › [graph icon] Default › Promote ORG-7K2Q9 — `SRC-2B7NM`
4. Another Source's graph of the same name: Sources › 1891 Census of England and Wales › [graph icon] Default — `SRC-8H1QD`
5. People › Adelaide Wilhelmina Robins-Hartley of Bethnal Green, Spinster › Timeline — `PER-9M3XT`
6. People › Adelaide Wilhelmina Robins-Hartley of Bethnal Green, Spinster › Family — `PER-9M3XT`
7. Sources › Register of Baptisms, Marriages and Burials… (a Source page: the title is the last crumb) — `SRC-4F8K2`
8. Sources (the section alone)

| Frame | View | Width | Shows |
| --- | --- | --- | --- |
| `hm-1a` | Toolbar + Back menu open | Regular pane 1102 × 900 | The eight rows at 800 pt; rows 1 and 2 cut the Source and graph at their maximum, row 1's Citations whole; row 3 highlighted |
| `hm-1b` | Toolbar + Back menu open | Wide pane 2296 × 1440 | The same menu, 800 pt, under Back |
| `hm-2` | One row alone | 560 pt menu (a narrow window) | Row 1 squeezed: Citations whole, the Source and the graph sharing the rest evenly; row 3 beside it with its short crumbs whole |
| `hm-3` | One row alone | 800 pt | Row 1 with the pointer on the cut Source crumb and its full title in the tooltip |

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The menu panel | Component | Extend (800 pt) | `macos/App/DesignSystem/Components/ContextMenu/PVContextMenu.swift` `PVContextMenuPanel`; width in `macos/App/Features/Workspace/WorkspaceToolbar.swift` `HistoryJumpMenuHost.panelWidth` | Same panel, wider |
| A menu row's highlight and keyboard | Component | Ship | `PVContextMenuItem` | Unchanged |
| The row's crumbs | Snowflake | Rethink | `WorkspaceToolbar.swift` `HistoryJumpRowLabel` | Draws crumbs, not one label |
| The crumbs' width rule | Component | New | `macos/App/DesignSystem/Components/Breadcrumbs/` `PVBreadcrumbsLayout` | The maximum and the fair share (HM-5, HM-6). Its second user is the toolbar's breadcrumb (S20-D9, S20-43), so it is a kit piece, not a row-local rule |
| A crumb | Component | New | `macos/App/DesignSystem/Components/Breadcrumbs/` `PVBreadcrumbLabel` | One crumb: its `›`, the graph icon if any, its name cut at its end with the tooltip; muted or leaf style. Its second user is the toolbar's breadcrumb (S20-D9, S20-43) |
| Section icon | Component | Ship | `PVGlyphView` | As today |
| Graph icon | Recipe | Ship | `PVGlyphView` with `PVGlyph.symbol(.network)` | The icon the Sources list and Promote's "Map the rest" already use for a graph |
| The ref | Snowflake | Ship | `HistoryJumpRowLabel` | As today |
| The toolbar's breadcrumb | Component | Ship (unchanged here) | `PVBreadcrumbs` | Changes in S20-D9 |

**Non-goals.** No new menu, popup or row component. No icon for a Source or a record crumb. No second line.

## 7. Handoff

When the board is agreed: the user writes the board, its file and frames on the **Board** line; S20-42's plan copies them. After S20-42 lands, this brief moves to `docs/deployment-plan/spike-20/design/archive/` and `completed.md` records it. S20-D9 then draws the toolbar's breadcrumb on this board's crumbs.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
