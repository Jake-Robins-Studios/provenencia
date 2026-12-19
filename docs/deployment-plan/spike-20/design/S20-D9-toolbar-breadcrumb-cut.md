# S20-D9 — The toolbar's breadcrumb cuts each crumb on its own

**Kind:** Claude Design board (**enhancement** of the workspace toolbar's breadcrumb: change its separator, its crumbs' styles, the graph icon and how a long crumb is cut; Back, Forward, their menu, the omnibar and every page are unchanged)
**Spike:** Provenencia Spike 20, Batch 22 — History rows read as layered crumbs
**View:** the toolbar's breadcrumb (the trail beside Back and Forward, above every page)
**Implements later as:** PR **S20-43**
**Board:** the [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), a new page "Toolbar breadcrumb" beside the page "History" (user, 2026-12-19). Agreed 2026-12-19, with two calls on what it drew: the names are 14pt (`bodySmall`), and at Wide a crumb may grow to 640pt (its Wide frame; where its notes say 280pt at Wide, the frame wins)
**Review:** with the plan, in [`../prs/S20-43-toolbar-breadcrumb-cut.review.md`](../prs/S20-43-toolbar-breadcrumb-cut.review.md)
**Depends on:** S20-D8 (agreed 2026-12-17; its crumbs are on the board's page "History")
**Related:** Batch 22's working rules in [`../deployment-plan.md`](../deployment-plan.md#batch-22--history-rows-read-as-layered-crumbs); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw the toolbar over the existing toolbar frames. Reuse the crumb the page "History" draws for the Back menu's rows (its `›`, its graph icon, its cut and tooltip); do not draw a second crumb.

## 1. Objective

Above every page, beside Back and Forward, the toolbar's breadcrumb names where the researcher is: "Sources / 1881 Census of England and Wales / Default / Citations". Today a long Source title or graph name pushes the crumbs after it out of the bar, so the page the researcher is on is the first thing cut. This board makes the breadcrumb read as the Back menu's rows now do: each crumb is cut on its own at the same maximum, a squeezed trail shares its room fairly and keeps its last crumb whole, an Evidence graph's crumb shows the graph icon, and the crumbs are separated by `›`.

**What stays.** The breadcrumb's place between Forward and the omnibar, its height, the crumbs it names and where each goes when clicked, the link crumbs' look, and the omnibar's width rule.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The crumbs | The same as a Back menu row's: the section (Sources, People, Events, Places, Organizations, Source types, Metadata fields, Properties), then the place's layers. A graph's Citations page: Sources › Source › graph › Citations. A Promote page: Sources › Source › graph › Promote ORG-7K2Q9. A person's section: People › Ada Robins › Timeline |
| Links | Every crumb but the last is a link to its place: medium weight, secondary text colour, the pointing hand on hover, in small-body (14pt) type, a step up from today's caption (user, 2026-12-19). The section crumb is a link too, except on the section's own list, where it is the only crumb |
| The last crumb | The page the researcher is on, not a link, in muted text. On a Source page it is the Source's ref (`SRC-4F8K2`), in today's code-style (monospaced) font; anywhere else it is a name ("Fire at York", "Citations", "Ada Robins") in the app's normal font at 14pt (user, 2026-12-19). Today every last crumb is monospaced |
| The separator | `›`, faint, as in a Back menu row (user, 2026-12-19). Today it is `/` |
| An Evidence graph's crumb | Shows the graph icon (three linked dots) before its name, in the colour of its text: a link's on a Citations or Promote page, the last crumb's on the graph itself |
| No other icons | The section crumb has no icon in the toolbar (the sidebar shows the section); a Source or a record crumb has none |
| The cut | Each crumb after the section is at most 280 pt, the Back menu's maximum, or 640 pt on a Wide pane (user, 2026-12-19). When the trail still does not fit, the last crumb keeps its width first; the crumbs before it share the rest, a crumb narrower than an even share keeping its width. A cut crumb ends in an ellipsis; a pointer resting on it shows its full text. The section crumb and the `›`s are never cut |
| The room | Between Forward and the omnibar. At the default window (pane 1102 pt) about 520 pt; the omnibar is up to 420 pt and keeps its width first |
| How long names get | A Source title of 120 characters ("Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837"); a graph name of 80; a person's name of 60 |

### 2.1 Copy

No new copy. The crumbs read the names the app already shows.

### 2.2 What this board is not

- The Back / Forward menu (S20-D8, agreed): its rows stay as drawn.
- The omnibar's width rule, Back and Forward, or the toolbar's height.
- An icon on the section, a Source or a record crumb.
- A tooltip that names a Source page's title on its ref crumb.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-43** | TB-1 to TB-7, TB-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| TB-1 | **The `›` separator.** Crumbs are separated by `›` in the faint text colour, as in a Back menu row. |
| TB-2 | **Link crumbs.** Every crumb but the last is a link: medium weight, secondary text, 14pt, the pointing hand on hover. |
| TB-3 | **The last crumb.** Muted, not a link. A Source page's ref is monospaced at 13pt; any other last crumb is in the app's normal font at 14pt. A section's own list shows its section crumb alone, muted. |
| TB-4 | **An Evidence graph's crumb shows the graph icon** before its name, the size the Back menu uses, in the colour of the crumb's text. |
| TB-5 | **Each crumb has a maximum width** of 280 pt (640 pt at Wide, TB-W1). A longer crumb is cut at its end with an ellipsis; a pointer resting on it shows its full text. |
| TB-6 | **A squeezed trail shares its room fairly.** The last crumb keeps its width (up to its maximum) first; the crumbs before it share the rest, a crumb narrower than an even share keeping its width and the others splitting what is left evenly. The section crumb and the `›`s are never cut. |
| TB-7 | **A short trail reads as today**, but for the `›` and the type: "Sources › SRC-0412" whole, on one line. |
| TB-W1 | **Wide.** On a Wide pane a crumb may grow to 640 pt before it is cut; its room grows with the pane, so most trails are whole. Nothing moves. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Toolbar breadcrumb | Between Forward and the omnibar, about 520 pt at 1102 pt; crumbs up to 280 pt | The same place, about 1700 pt; crumbs up to 640 pt | Nothing moves; the trail stays left beside Forward |

---

## 5. Suggested frames

Draw only the toolbar (Back, Forward, the breadcrumb, the omnibar) above the top of a plain page.

**Data** (invent every record):

1. Citations page: Sources › Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837 › [graph icon] Baptisms, page 214: Ada Robins and her three younger siblings › Citations
2. The same graph's canvas: Sources › Register of Baptisms… › [graph icon] Baptisms, page 214… (the graph is the last crumb, muted, with its icon)
3. A Source page: Sources › SRC-4F8K2 (monospaced)
4. People › Adelaide Wilhelmina Robins-Hartley of Bethnal Green, Spinster › Timeline
5. Sources (the section's own list)

| Frame | View | Width | Shows |
| --- | --- | --- | --- |
| `tb-1a` | Toolbar | Regular pane 1102 × 900 | Trail 1, squeezed: Citations whole, the Source and the graph sharing the rest evenly, the graph icon on its link |
| `tb-1b` | Toolbar | Wide pane 2296 × 1440 | Trail 1 with the Source cut at 640 pt, the graph and Citations whole |
| `tb-2` | The breadcrumb alone | Regular | Trails 2 to 5 stacked, one per line: the graph as the last crumb, the ref, a person's section, the section alone |
| `tb-3` | The breadcrumb alone | Regular | Trail 1 with the pointer on the cut Source crumb and its full title in the tooltip |

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The breadcrumb | Component | Extend | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbs.swift` `PVBreadcrumbs` | Draws its section crumb, then the rest through the crumb width rule; `›` in place of `/` |
| A crumb | Component | Extend (link, current and ref styles) | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift` `PVBreadcrumbLabel` | The Back menu's crumb (S20-D8). A link crumb and a ref crumb are its styles, not a second crumb |
| The crumbs' width rule | Component | Extend (a Wide maximum) | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbsLayout.swift` `PVBreadcrumbsLayout` | The Back menu's fair share; 280 pt, or 640 pt for the toolbar at Wide |
| Graph icon | Recipe | Ship | `PVGlyphView` with `PVGlyph.symbol(.network)` | As in the Back menu |
| The toolbar | Snowflake | Ship | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `WorkspaceToolbar` | Back, Forward and the omnibar unchanged |
| The Back / Forward menu | Snowflake | Ship | `WorkspaceToolbar.swift` `HistoryJumpRowLabel` | Its trail is drawn by The breadcrumb; it looks as drawn in S20-D8 |

**Non-goals.** No new crumb, layout or toolbar component. No icon for the section, a Source or a record crumb. No second line.

## 7. Handoff

When the board is agreed: the user writes the board's page and frames on the **Board** line; S20-43's plan copies them and moves from `Blocked — on board S20-D9` to `Planned`. After S20-43 lands, this brief moves to `docs/deployment-plan/spike-20/design/archive/` and `completed.md` records it.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
