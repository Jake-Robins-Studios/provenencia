# S20-D5 — The Person page's Timeline rows without their +N badge

**Kind:** Claude Design board (**enhancement** of the Person page's Timeline frames: change the event row's date · place line only; the page, its header, its other sections and the rest of the Timeline are unchanged)
**Spike:** Provenencia Spike 20, Batch 11 — Conclusion lists show what was chosen
**View:** the Person page, Timeline section (its event rows)
**Implements later as:** PR **S20-30**
**Board:** agreed 2026-12-12. The [Person Detail board](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), its file "Person Detail - Timeline", the event rows' frames
**Review:** with the plan, in [`../prs/S20-30-list-rows-drop-badges.review.md`](../../prs/S20-30-list-rows-drop-badges.review.md)
**Depends on:** —
**Related:** working rule "(Batch 11) A Conclusion list row shows what the reconciler chose…" in [`../deployment-plan.md`](../../deployment-plan.md#batch-11--conclusion-lists-show-what-was-chosen), which takes in the Timeline's event rows (user, 2026-12-11); S20-D2 (the four Conclusion lists, the same removal, also gating S20-30); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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
This brief is an **enhancement**: change the Timeline's event rows in place. Do not redraw the Person page or the Timeline's markers, folds or cards.

## 1. Objective

On a Person's page, each event row in the Timeline shows the event's title, then its role badges and its date · place line. When the event's places compete, a small "+1" or "+2" badge follows the place, and VoiceOver adds "2 more places". The number says nothing a researcher acts on here: the event's own page marks the place as mixed, one click away. The badge and its spoken words go. The row shows the place the reconciliation chose.

**What stays.** Everything else in the row: the age flag, the picture, the title, the role badges ("Subject", "Witness"), the date · place line's date and place, the "via" links to an organization, the participants' cards, the row's spacing and focus ring.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Timeline event row | Age flag in the gutter; the event's picture (or the event mark); the title as a heading, two lines at most; under it one line: the role badges, then the date · place line with the date in mono; then any "via" links and the participants |
| Competing places | An event whose evidence names places on different chains ("Bremen" against "Hamburg") keeps them all; the first is shown |
| Mixed | On the Event's own page, the place row with competing places carries the mixed mark. Unchanged |

### 2.1 Copy

| Where | Today | After |
| --- | --- | --- |
| Timeline event row, VoiceOver | "Marriage of Johann Weber and Maria Schulz, 4 Jun 1844, Bremen, 2 more places, as Subject, age 27" | "Marriage of Johann Weber and Maria Schulz, 4 Jun 1844, Bremen, as Subject, age 27" |

No new copy.

### 2.2 What this board is not

- The Conclusion lists (S20-D2).
- The Person page's header, its life lines (they show the mixed mark, not a badge), Family, Gallery, Sources and households.
- The Event page and its mixed mark.
- Any new mark, hint or tooltip in place of the badge.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-30** | TL-1, TL-2, TL-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| TL-1 | **No badge after the place.** An event row whose places compete shows the date · place line with no badge; the line ends where the place ends. |
| TL-2 | **Nothing takes its place.** The role badges, the line's sizes and the row's height are unchanged; a long place still cuts with an ellipsis. |
| TL-W1 | **Wide.** As today: the Timeline arranges as it does now at Wide. Nothing moves. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Person page, Timeline section | As today | As today | Nothing: the event row loses a badge at both widths |

---

## 5. Suggested frames

**Data** (invent every record): Johann Weber's Timeline. "Birth of Johann Weber", 12 Mar 1817 · Bremen, Subject, age 0; "Marriage of Johann Weber and Maria Schulz", 4 Jun 1844 · Bremen (Hamburg and Lübeck also competing), Subject, age 27, with Maria Schulz (Subject) and Friedrich Weber (Witness); "Fire at the Weber farm", 1849 · Lilienthal, via the Weber household.

| Frame | View | Width | Shows |
| --- | --- | --- | --- |
| `tl-1a` | Person page, Timeline | Regular 1102 × 900 | The three rows; the marriage's line ends at "Bremen" |
| `tl-1b` | Person page, Timeline | Wide 2296 × 1440 | The same, as today's Wide Timeline |

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Timeline event row | Snowflake | Ship | `macos/App/Features/Conclusions/PersonTimelineSection.swift` | Unchanged but for its line |
| The row's line | Snowflake | Ship (loses its +N) | `macos/App/Features/Conclusions/EventsListView.swift` `EventSecondaryLine` | Shared with the Events list row (S20-D2) |
| Date · place line | Component | Ship (loses its trailing +N) | `macos/App/DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift` | No trailing badge |
| Role badge | Component | Ship | `macos/App/DesignSystem/Components/Badge/PVBadge.swift` | Unchanged |
| "+N" badge | Component | Remove from this row | `PVBadge.moreCount` | Stays in the kit for the Source page's Artifact row |

**Non-goals.** No new kit piece, mark or tooltip. No change outside the Timeline's event rows.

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