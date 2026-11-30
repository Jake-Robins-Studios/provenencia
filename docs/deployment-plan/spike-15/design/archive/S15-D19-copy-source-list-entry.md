# S15-D19 — Source page: the Source menu and Copy source-list entry

**Kind:** Claude Design board (**enhancement** of the Source page frames: the header's top-right Copy… and Delete icon buttons become one ⋮ Source menu that also holds Copy source-list entry; its toasts. Extend those frames; nothing else on the page changes)
**Spike:** Provenencia Spike 15, slice 9
**View:** the Source page (its pinned header)
**Implements later as:** PR **S15-23**
**Board:** agreed 2026-11-30 (user). [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK): page *Source page*, section "Source menu", frames `d19-2` (the ⋮ menu, Regular), `d19-3` (a type with no list format), `d19-4` (the toasts); `page` and `page-wide` show the menu in the header at Regular and Wide. **Board decision that changes the brief (user, 2026-11-30):** the button is a row of a new ⋮ menu at the header's top right, with Copy Source… and Delete Source…, not a button in the Metadata header; a copy is confirmed by a success toast that shows the entry
**Review:** with the plan, in [`../prs/S15-23-copy-source-list-entry.review.md`](../../prs/S15-23-copy-source-list-entry.review.md)
**Depends on:** S15-16 (landed #914): the render request that renders a Source's list form; S15-21 (landed #930): the rich-text pasteboard write; S15-03 (landed #766) and [S15-D1](archive/S15-D1-source-page.md): the page and its header. S15-D1's citation preview (SD-11 – SD-13) is not built (user, 2026-11-13); this board replaces it
**Related:** working rules "Boards flag needed fields; the engine decides the rows", "One render request for previews and the list entry" and "Citations render on demand, from SQL" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [`evidence-explained-citation-map.md` § 6.10](../../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide); [S15-D22](archive/S15-D22-value-mark-control.md) (the board's first ⋮ row menu)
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

This brief is an **enhancement**: change the Source page header's top right in the existing Regular and Wide frames. If the board still holds S15-D1's "Citation" section (frames 10a, 10b, 11), delete it: it is not built.

## 1. Objective

A Source type can have a **source-list entry** format: the line a bibliography prints for the Source: "Kansas. Ottawa County. 1880 U.S. census, population schedule." for a census, "Andreas, Alfred Theodore. *History of the State of Kansas*. Chicago: A. T. Andreas, 1883." for a book, its title in italics. The entry reads the Source alone, so it belongs to the Source page. This board gathers the header's Source actions into one ⋮ menu: **Copy source-list entry**, which copies the entry with its italics, then **Copy Source…** and **Delete Source…**, which were the header's two icon buttons.

**What stays.** Everything else on the page: the cover, title and meta row, Description, Credibility, the Metadata board, Evidence graphs, Artifacts, Notes, and the Regular and Wide arrangement. What Copy Source… and Delete Source… open (the Copy Source form, the DeleteImpact confirm) is unchanged. Full and short notes are copied where Citations are shown (the provenance sheet).

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The header | Pinned: cover, title, the ref · type · date · Private row; at the top right, today, a Copy… icon button and a Delete icon button |
| The entry | Rendered by the engine from the type's list format and the Source's own values: title, date, the Source's metadata. Artifact, graph and Citation values never appear in it |
| No format | A type with no list format has no entry. Every seeded type has one; a researcher's own type may not |
| When it is built | When the menu row is chosen, from the Source as saved at that moment; nothing is shown or held before |
| Missing fields | Not shown here. The Metadata board flags each field the entry needs (S15-D20) |

### 2.1 Copy

| Where | Text |
| --- | --- |
| ⋮ button tooltip and VoiceOver label | More for SRC-2KB83, History of the State of Kansas |
| Menu rows | Copy source-list entry · Copy Source… · Delete Source… |
| The first row while the entry is built | Building source-list entry… (disabled) |
| Success toast, title and message | Source-list entry copied · the entry as plain text |
| Failure toast (danger), title and message | Couldn't build the source-list entry · the engine's error message |
| Empty toast (info), title | Nothing to copy: the source-list entry is empty. |

### 2.2 What this board is not

- S15-D1's citation preview: no rendered entry on the page, no full or short note, no Citation picker, no Missing callout.
- Copying several Sources' entries at once (from the Sources list); the Sources list's row menu is unchanged.
- A new kit component.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-23** | SL-1 – SL-6, SL-W1 on the Source page header | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| SL-1 | **The Source menu.** The header's top right holds one icon-only ⋮ menu button (the kit's MenuButton, as the Metadata rows' ⋮), in place of the Copy… and Delete icon buttons; its menu opens leftward from the button's trailing edge, 220pt wide. Rows, in order: Copy source-list entry, Copy Source…, Delete Source…. Its label names the Source (§ 2.1). |
| SL-2 | **Copy source-list entry.** Choosing it closes the menu, builds the entry, and copies it as rich text (italics kept) and as plain text. A success toast "Source-list entry copied" shows the entry as its message; VoiceOver hears the toast. |
| SL-3 | **No format, no row.** When the Source's type has no list format, the menu has only Copy Source… and Delete Source…. Changing the type back to one with a format brings the row back. |
| SL-4 | **Building.** While the entry is built, the row reads "Building source-list entry…" and is disabled. Each choice builds the entry afresh, so after any edit it copies the new entry. |
| SL-5 | **Failure.** When the entry cannot be built, a danger toast says "Couldn't build the source-list entry" with the error's message; nothing is copied. |
| SL-6 | **Empty.** When the format renders nothing for this Source, an info toast says "Nothing to copy: the source-list entry is empty."; nothing is copied. |
| SL-W1 | **Wide.** The header keeps its band; the ⋮ sits at its top right at both widths. No other arrangement changes. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page | The ⋮ at the header's top right | The same, at the top right of the header's band | Nothing: the menu replaces two buttons in place |

---

## 5. Frames on the board

**Data.** A book Source "History of the State of Kansas" (SRC-2KB83), type **Book**, Author sort "Andreas, Alfred Theodore", Place of publication "Chicago", Publisher "A. T. Andreas", dated 1883: its entry is "Andreas, Alfred Theodore. *History of the State of Kansas*. Chicago: A. T. Andreas, 1883.". A census Source: "Kansas. Ottawa County. 1880 U.S. census, population schedule.". "Letter from Mary Hale, 1902" of the researcher's type **Family letter**, which has no list format.

| Frame | Requirement | Shows |
| --- | --- | --- |
| `page` | SL-1 | Regular pane 1102 × 900: the header's ⋮ at the top right |
| `page-wide` | SL-W1 | Wide pane 2296 × 1440: the same, in the header's band |
| `d19-2` | SL-1, SL-4 | The ⋮ menu open: Copy source-list entry, Copy Source…, Delete Source… |
| `d19-3` | SL-3 | The letter's menu: Copy Source… and Delete Source… only |
| `d19-4` | SL-2, SL-5, SL-6 | The success, info and danger toasts alone, top-trailing |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Source header | Snowflake | Extend | `macos/App/Features/Sources/SourcePageIdentityHeader.swift` `SourcePageIdentityHeader` | Its top-right Copy… and Delete icon buttons go; the ⋮ menu takes their place |
| ⋮ menu | Component | Ship | `PVMenuButton` (`icon: .ellipsis`, `iconOnly`, `menuEdge: .trailing`) with `PVActionMenuItem` rows | As the Metadata rows' ⋮ (S15-D22). Not a local menu |
| Toast | Component | Ship | `PVToast` through `session.toasts` | Success with the entry, info, danger; the toast announces itself |

**Non-goals.** No new kit component. No rendered entry on the page. No Callout for missing fields. No change to the Sources list's row menu.

---

## 7. Handoff

S15-23's plan copies SL-1 – SL-6, SL-W1, the copy and the inventory. When S15-23 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
