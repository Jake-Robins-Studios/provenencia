# S19-D13 — The composer joins the Evidence graph board as a page of the graph

**Kind:** Claude Design board (**enhancement** of the Evidence graph board: the Citation composer's page and its three components now live on this board, moved from the composer's own board; this brief labels the page as a page of the graph and draws its toolbar crumb and Back menu row "Citations"; the composer's frames are otherwise kept as drawn)
**Spike:** Provenencia Spike 19, Slice 4 — The Citation editor
**View:** the Citation composer, as a page of the Evidence graph (one page)
**Implements later as:** PR **S19-28**
**Board:** agreed (user, 2026-12-16). The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd. The composer's page (`Citation Composer`) and its components (`Composer Frame`, `Artifact Viewer`, `Citation Header`) were copied onto it unchanged on 2026-12-16 from the composer's own board (https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc), which is no longer updated (user, 2026-12-16: one project). As drawn, `cg-1a` and `cg-1b` are the frames `co1a` and `co1b` (labelled 1a, 1b) with the strip above them; `cg-2` has the anchor `cg2`
**Review:** with the plan, in [`../prs/S19-28-composer-page-of-graph.review.md`](../../prs/S19-28-composer-page-of-graph.review.md)
**Depends on:** S19-D2 (archived): New Citation and Edit Citation in the Citations control; S19-D8 (archived): the composer without Observations, Done in the Citation header
**Related:** working rules "The composer is a page of the Evidence graph", "The composer's crumb reads 'Citations'" and "Every move between the cards and the composer is a history entry" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [composer-in-graph.md](../../composer-in-graph.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Design system layers:** [`docs/design-system-layers.md`](../../../../design-system-layers.md)
**Skill:** [`add-design-brief`](../../../../../.agents/skills/add-design-brief/SKILL.md); [`add-ui-component`](../../../../../.agents/skills/add-ui-component/SKILL.md)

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

This brief is an **enhancement**. The composer's page is already on this board, next to the Citations control: work on it there. Do not redraw the composer, its viewer, its fields or its metadata sheet, and do not start a second composer page. The composer's two columns are a later brief (S19-D9).

## 1. Objective

The Citation composer is now a **page of the Evidence graph**, not a place of its own. The graph shows either its cards or the composer. To the researcher nothing moves: the composer still fills the window, Done and Save citation return to the cards with the Citation selected, and Back returns to where they came from. Two things on screen change:

- **The crumb.** On the composer the toolbar's last crumb reads **Citations**. It no longer names a Subject ("Citation for John Hale" goes).
- **The Back menu row.** A composer entry in the Back and Forward menus reads "*Source* · *graph* · Citations".

The board follows the app: one Evidence graph project, with the composer as one of its pages.

**What stays.** Every composer frame as drawn by S19-D8 (the viewer beside the 440 pt Citation column, Done in the pinned Citation header, the new-Citation and Citation-menu frames), the metadata sheet frames, the viewer and Artifact menu frames, the cards, the Citations control and the sheets.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Evidence graph | One Source's working canvas of Subjects and bridges. Its pages: the cards (the canvas) and the Citation composer |
| Citation composer | Edits one Citation of the graph: where it is on its Artifact and what it says. Fills the graph's pane; the canvas is not drawn behind it |
| Ways in | Edit Citation (a Citation's right-click menu in the Citations control), New Citation (the same control), a Citation link (a Person's provenance sheet, a delete-impact Citation row) |
| Ways out | Done and Save citation show the cards with the Citation selected; Back returns to the page before |
| Toolbar | Back and Forward, then the crumbs: Sources › *Source* › *graph* › *page*. On the cards the graph's crumb is the last one; on the composer the last crumb is "Citations" and the graph's crumb shows the cards |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Composer's last crumb | Citations |
| Composer's row in the Back and Forward menus | Ross Township parish register · Default · Citations |
| Composer page's intro on the board | Names it a page of the Evidence graph (CG-1) |

"Citation for …" goes from the crumb and the menus. No other copy changes.

### 2.2 What this board is not

- The composer's two columns and the metadata board in a column (S19-D9, S19-17).
- Auto Transcribe's Cancel (S19-D12, S19-29).
- The Sources graph form's link under a locked Artifact (S19-31Q: words only, no brief).
- The Graph menu (S19-22: a menu bar menu, no brief).
- Any change to the cards, the Citations control, the sheets or the composer's own content.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-28** | CG-1 – CG-4, CG-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CG-1 | **A page of the graph.** The composer's page sits on the Evidence graph board after the Citations control's page, named "Citation composer". Its intro says it is a page of the Evidence graph: opened by Edit Citation or New Citation in the Citations control or by a Citation link; it fills the graph's pane in place of the cards; Done and Save citation show the cards with the Citation selected. Remove the old board's banner ("Claude Design board · Spike 19 · S19-D8 → PR S19-16") and any line that calls the composer a board or place of its own. Its components (`Composer Frame`, `Artifact Viewer`, `Citation Header`) load from this board and draw from the fresh kit. |
| CG-2 | **The crumb reads "Citations".** Draw the toolbar strip above the composer's Regular frame: Back and Forward, then the kit Breadcrumbs "Sources › Ross Township parish register › Default › Citations". "Citations" is the current crumb (not a link); "Default", the graph's crumb, is a link to the cards. The crumb names no Citation and no Subject. Every crumb drawn on the composer's page (the mock crumbs that read "Citation") reads "Citations". |
| CG-3 | **The Back menu row.** Draw the toolbar strip of the cards page (crumbs "Sources › Ross Township parish register › Default", "Default" current) with its Back menu open, as the native menu. History is the Person page "John Hale", then the composer on CIT-7K2QM, then the cards (Done), so the menu lists, most recent first: "Ross Township parish register · Default · Citations", then "John Hale". The composer's row names no Citation and no Subject. |
| CG-4 | **Nothing behind.** The composer frames show the composer alone in the pane: no canvas, cards, Citations control or add-card toolbar drawn behind or around it. |
| CG-W1 | **Wide.** The toolbar strip at Wide is the same strip, the crumbs left-aligned; the composer's Wide frame is unchanged (S19-D8's CO-W1). The Back menu is the same native menu at both widths: draw it at Regular only. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Citation composer, with its toolbar strip | Toolbar strip above the 1102 pt pane; the viewer, then the 440 pt Citation column | The same strip above the 2296 pt pane; the viewer wider | Nothing: only the viewer's width changes, as drawn |

---

## 5. Suggested frames

**Data** (as S19-D8; invent every record): Source "Ross Township parish register"; its Evidence graph "Default"; Artifact "Parish register, page 12" with CIT-7K2QM "Household of John Hale" and CIT-4PX7D "Baptism of Thomas Hale"; a Person "John Hale".

| Frame | Requirement | Draw |
| --- | --- | --- |
| `cg-1a` | CG-2, CG-4 | The composer's existing Regular frame (`co1a`, CIT-7K2QM open) with the toolbar strip drawn above the pane |
| `cg-1b` | CG-W1 | The composer's existing Wide frame (`co1b`) with the same strip above |
| `cg-2` | CG-3 | The cards page's toolbar strip alone, at Regular, with the Back menu open |

Draw only the toolbar strip above the pane, not the window's title bar or the sidebar. Reuse `co1a` and `co1b` for `cg-1a` and `cg-1b`: add the strip to them rather than copying the frames.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Breadcrumbs | Component | Ship | `PVBreadcrumbs` (`WorkspaceToolbar.breadcrumbItems`) | The last crumb is the page's: "Citations" on the composer. Not a new crumb control |
| Back and Forward menus | Feature chrome | Ship | `WorkspaceToolbar.historyButton`; row text from `WorkspaceLocationLabels.historyRowLabel` | Draw as the kit's ContextMenu (a native menu); the composer's row ends "· Citations" |
| Citation composer page | Snowflake | Ship (moved) | `CitationComposerView` | Shown in the Evidence graph's place in place of the cards; content unchanged |
| Citation header, Done | Component | Ship | `PVSectionHeader` with `actions:`, `PVButton` primary | Unchanged from S19-D8 |
| Evidence graph cards page | Snowflake | Ship | `EvidenceGraphContent`, shown by the place root `EvidenceGraphView` | Not drawn behind the composer |

**Non-goals.** No new kit component. No new toolbar control or crumb style. No graph drawn under the composer. No change to the composer's content.

---

## 7. Handoff

When the board is agreed: record the frames on the **Board** line. S19-28's plan copies CG-1 – CG-4, CG-W1 and the inventory, and moves from `Blocked — on board S19-D13` to `Planned`. When S19-28 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
