# S20-D2 — The Conclusion list rows without their +N badges

**Kind:** Claude Design board (**enhancement** of the Conclusion list frames: People, Events, Places and Organizations; change the rows only, the pages around them are unchanged)
**Spike:** Provenencia Spike 20, Batch 11 — Conclusion lists show what was chosen
**View:** the Conclusion lists (People, Events, Places, Organizations), one shared list page
**Implements later as:** PR **S20-30**
**Board:** agreed 2026-12-12. One board per list: [Persons](https://claude.ai/artifact/MQtjRymfDNraEx9roK69q4), [Events](https://claude.ai/artifact/HP8p5mK3BFhNzFRrP5UK9w), [Places](https://claude.ai/artifact/7QZuvQPW6EGe1owU7QCn4i), [Organizations](https://claude.ai/artifact/L4zFfXCqrjspxaHvfbiR5k); each board's frames `1a` (Regular) and `1b` (Wide), sections 2–6 (selection, refreshing, loading, empty, failure) and its row-rules table, with the decision "no +N (S20-D2)". The boards keep the list's Wide as built: CL-W1 (a), the title column takes the extra width, the updated column and the ref stay at the trailing edge (user, 2026-11-23)
**Review:** with the plan, in [`../prs/S20-30-list-rows-drop-badges.review.md`](../../prs/S20-30-list-rows-drop-badges.review.md)
**Depends on:** —
**Related:** working rule "(Batch 11) A Conclusion list row shows what the reconciler chose…" in [`../deployment-plan.md`](../../deployment-plan.md#batch-11--conclusion-lists-show-what-was-chosen); S20-D5 (the Person page's Timeline rows, the same removal, also gating S20-30); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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
This brief is an **enhancement**: change the list rows in place. Do not redraw the list page, its header or its states.

## 1. Objective

Each Conclusion list row today carries a small "+1" or "+2" badge:

- **Title +N** on a Places or Organizations row: how many other names the record keeps past the one in its title.
- **Place +N** on a People row (after the place of its birth or death line) and on an Events row (after its place): how many other places still compete with the one shown.

Neither number says what it counts, and a researcher acts on neither from a list. The badge goes, and so does its VoiceOver words ("and 1 other name", "1 more place"). A row shows what the record's reconciliation chose: one title, one place.

**What stays.** Everything else in the row: the thumbnail, the title and its styles (a name, an italic research label, a mono ref), the second line, the "Updated" column, the trailing ref, the selected row's look, the row height. The record's own page still lists its other names and marks a competing place as mixed; it is not on this board.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Kept names | A Place or an Organization can keep several names ("Montréal", "Montreal"). The first titles the row |
| Competing places | A birth, a death or an event whose evidence names places on different chains ("York" against "Leeds") keeps them all; the first is shown. Places on one chain fold into one and are not counted |
| Mixed | On a Person's or an Event's page, a place row with competing places carries the mixed mark. Unchanged |
| Row | Thumbnail 44pt, title (one line, cut at the tail), optional second line, the "Updated" column, the ref in mono at the trailing edge |

### 2.1 Copy

| Where | Today | After |
| --- | --- | --- |
| Places row, VoiceOver | "Montréal, and 1 other name, in Québec, Canada, PLC-2MT40" | "Montréal, in Québec, Canada, PLC-2MT40" |
| Organizations row, VoiceOver | "Smith, and 1 other name, Household, ORG-1" | "Smith, Household, ORG-1" |
| People row, VoiceOver | "Robins, James, PER-1, born 1817, York, died 1880, Toronto, 1 more place" | the same without ", 1 more place" |
| Events row, VoiceOver | "…, 4 Jun 1844, Bremen, 2 more places" | the same without ", 2 more places" |

No new copy.

### 2.2 What this board is not

- The Person page, its Timeline rows (S20-D5), the Event, Place and Organization pages, their mixed mark and their other-names lists.
- The "+N" on a Source page's Artifact row (its graph line): it stays.
- Any new mark, hint or tooltip in place of the badge.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-30** | CL-1 – CL-5, CL-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CL-1 | **Places row.** No badge after the title. The title keeps its one line and its tail cut; the chain line under it is unchanged. |
| CL-2 | **Organizations row.** No badge after the title. The type line under it is unchanged. |
| CL-3 | **People row.** No badge after the birth's or the death's place. The *b.* and *d.* lines sit side by side as today, each date muted, each place italic, cut at the tail. |
| CL-4 | **Events row.** No badge after the place. The date · place line is unchanged. |
| CL-5 | **Nothing takes the badge's place.** The title or place ends where its text ends; the row's height, its columns and the selected row's ink are unchanged. A row with a long title or place still cuts it with an ellipsis before the "Updated" column. |
| CL-W1 | **Wide.** As today (CL-W1 (a)): the title column takes the extra width; the updated column and the ref stay at the trailing edge. Nothing is added at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Conclusion list (each kind) | Header, then the list filling the pane between the gutters | The title column takes the extra width | Nothing: the rows lose a badge at both widths |

---

## 5. Suggested frames

**Data** (invent every record):

- Places: "Montréal" (also kept as "Montreal"), in Québec, Canada, PLC-2MT40; "York", in Ontario, Canada; "Home" (an italic research label, no name).
- Organizations: "Smith" (also kept as "Smith family"), Household; "the Brown household" (label), Household; ORG-7QW3E (ref only).
- People: "Robins, James", *b.* 1817 · York (Leeds also competing), *d.* 1880 · Toronto; "Weber, Anna", *b.* 3 May 1790 · Bremen, *d.* 1851.
- Events: "Marriage of Johann Weber and Maria Schulz", 4 Jun 1844 · Bremen (Hamburg and Lübeck also competing); "Fire at York", 1849 · York.

| Frame | View | Width | Shows |
| --- | --- | --- | --- |
| `cl-1a` | Places list | Regular 1102 × 900 | The rows above, "Montréal" selected; no badge |
| `cl-1b` | Places list | Wide 2296 × 1440 | The same, the title column wide |
| `cl-2` | Organizations list | Regular | The rows above; no badge |
| `cl-3` | People list | Regular | The rows above; no badge on "Robins, James" |
| `cl-4` | Events list | Regular | The rows above; no badge on the marriage |

The Wide frame is drawn once (Places): the other kinds arrange the same.

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| List page and its rows | Component | Ship | `macos/App/DesignSystem/Components/List/PVList.swift`, `macos/App/DesignSystem/Components/ListPageHeader/PVListPage.swift` | Unchanged |
| Row title | Component | Ship (loses its trailing +N) | `macos/App/DesignSystem/Components/TitleText/PVTitleText.swift` | A name, an italic label or a mono ref; no trailing badge |
| Date · place line | Component | Ship (loses its trailing +N) | `macos/App/DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift` | The People and Events rows' second line; no trailing badge |
| "+N" badge | Component | Remove from these rows | `macos/App/DesignSystem/Components/Badge/PVBadge.swift` `moreCount` | Stays in the kit for the Source page's Artifact row |
| People row's *b.* and *d.* lines | Snowflake | Ship (loses its +N) | `macos/App/Features/Conclusions/PersonsListView.swift` `PersonLifeLine` | Two date · place lines side by side |
| Events row's line | Snowflake | Ship (loses its +N) | `macos/App/Features/Conclusions/EventsListView.swift` `EventSecondaryLine` | One date · place line; the Timeline row (S20-D5) reuses it |
| Chain line, type line | Snowflake | Ship | `macos/App/Features/Conclusions/ConclusionListRow.swift`, `PlacesListView.swift`, `OrganizationsListView.swift` | Unchanged |

**Non-goals.** No new kit piece, mark or tooltip. No change to a page other than the four lists.

## 7. Handoff

When the board is agreed: the user writes the board, its section and frames on the **Board** line; S20-30's plan copies them. After S20-30 lands, this brief moves to `spike-20/design/archive/` and `completed.md` records it.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.