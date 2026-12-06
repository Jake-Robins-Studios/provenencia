# S17-D7 — Person page Timeline: a row reached through an organization

**Kind:** Claude Design board (**enhancement** of the Person board's Timeline frames: a "via" link on an event row the person reached through a membership. The header, the switcher, the lifeline, the markers, the folds and every other row stay as they are)
**Spike:** Provenencia Spike 17, slice 5
**View:** the Person page, Timeline section
**Implements later as:** PR **S17-12**
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Timeline`, frames `tv-1a`, `tv-1b`, `tv-2`, `tv-3` (agreed 2026-12-06)
**Review:** with the plan, in [`../prs/S17-12-organization-events-on-the-timeline.review.md`](../prs/S17-12-organization-events-on-the-timeline.review.md)
**Depends on:** S17-11 (landed [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167)): Affiliations, whose row title and organization mark the via link reads like; S17-D2 (archived): the organization mark and kind colors
**Related:** working rule "An organization's event reaches a member's Timeline through the membership window" in [`../deployment-plan.md`](../deployment-plan.md#the-timeline-and-households); [`../organizations.md` § The membership window](../organizations.md#the-membership-window); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is an **enhancement**: add the via link to the Person page's existing Timeline frames. Do not start a second Person page or a second Timeline, and do not change the header, the switcher, the lifeline or the other sections.

## 1. Objective

A household's residence, a regiment's battle or a congregation's founding is an event of the organization, not of each member. When a person belongs to the organization at the time, the event belongs on their Timeline too. This board adds those rows: an event the person reached through a membership is an ordinary Timeline row, marked **via** the organization it came through, and the via link opens the Organization page.

**What stays.** The Timeline's row anatomy (age flag, picture, title, date and place line, other people at the right), its order, its lifeline of years, its birth and death markers, its folds and its undated group. A via row is drawn exactly like any row; only the via link tells it apart. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Membership window | A membership's dates, with an open side closed by the person's birth or death. "Member as of 1911" for a child born 1905 reaches from 1905 to their death. The engine decides which events pass; the board draws what it is sent |
| Organization event | An event the organization took part in: a household's residence, a regiment's battle. It has its own people, date and place like any event |
| Via row | One event the person reached through one or more memberships. The person has no role on it: no role badges |
| Own row wins | When the person also took part in the event directly, the row is their own row, with their roles, and no via link |
| Several organizations | When two of the person's organizations both took part (a household and a church at one residence), the row names each, in the Affiliations order |
| Organization title | First kept name ("Smith"); with no name, its research label in italic ("the Smith household"); with neither, its ref in mono (`ORG-5HS2K`). As on Affiliations |
| Undated | An organization event with no date goes to the Timeline's undated group, as any undated event does |
| Scale | Most people reach none to five via rows. A heavy case: a member of an organization with 300 events, of which a lifetime's share passes; the Timeline's existing fold ("Show N more" after 50) covers it |
| Kind look | The organization mark in the link's ink, as the Affiliations rows draw it (neutral since 2026-12-05) |

### 2.1 What this board is not

- The household line on Affiliations, "Also in this household" (S17-13, its own brief S17-D8).
- A filter or toggle that hides via rows.
- A quieter or second row style for via rows, on the list or the lifeline (user, 2026-12-06: same row, mark only).
- A via mark on the Event page, the Organization page or the Events list.
- Editing a membership's dates from the Timeline.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-12** | TV-1 – TV-6, TV-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| TV-1 | **Where.** On a via row, the via link sits on its own line under the date and place line. A via row has no role badges, so its date and place line starts with the date |
| TV-2 | **The link.** The organization mark, 12pt, in the link's ink (not plum: Affiliations rows went neutral on 2026-12-05 because plum reads as the female gender tint); the word "via"; the organization's title (name plain, research label italic, ref mono). One ink link (the kit's InkLink in secondary ink) per organization: "via the Smith household". Activating it opens the Organization page; Back returns the keyboard to that link |
| TV-3 | **Several organizations.** One link per organization, one per line, in the order the engine sends: "via the Smith household", then "via St Mary's Church" under it. Each is its own link |
| TV-4 | **The rest of the row.** The age flag, picture, title, date and place line and the other people's cards are exactly as on a direct row. The row's title opens the Event page as today. The row's dot on the lifeline of years is the same as every row's |
| TV-5 | **Undated.** A via row with no date sits in the undated group, with its via link, as any undated row |
| TV-6 | **Spoken.** VoiceOver reads the row as today, with "via the Smith household" where a direct row says "as Subject". Each link reads "Open the Smith household" |
| TV-W1 | **Wide.** The Timeline keeps its Wide arrangement. The via links stay under the date and place line; the people's cards keep their Wide grid. No new column |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Person page, Timeline | Lifeline, rows with their via links under the date and place line | The same, with the people's cards in their three-column grid | Nothing moves (the row's line has no more to show) |

---

## 5. Suggested frames

Draw the pane only; no app sidebar. Extend the existing Timeline frames of the Person board.

| Frame | Shows |
| --- | --- |
| `tv-1a` | Regular, 1102 × 900: Mary Smith, born 1905, a member of "the Smith household" (research label) as of 1911. Her own Birth row (1905, as Subject), then the household's Residence row (1911, via the Smith household, with John and Anne Smith's cards at the right). The household's 1901 residence is not on her Timeline |
| `tv-1b` | Wide, 2296 × 1440: the same page |
| `tv-2` | Regular: John Smith, 1895–1970, a member of "Royal Air Force" with no dates: rows "First World War" (1914–1918, via Royal Air Force) and "Second World War" (1939–1945, via Royal Air Force) between his own events; one row reached through two organizations: "via the Smith household" and "via St Mary's Church", one per line; one undated via row in the undated group |
| `tv-3` | The via link alone, in its states: rest, hover, keyboard focus, pressed; and titled by a name, a research label (italic) and a ref (mono) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Timeline event row | Snowflake | Extend | `PersonTimelineEventRow` in `macos/App/Features/Conclusions/PersonTimelineSection.swift` | The via links stack under the date and place line; nothing else changes |
| Via link | Component | Ship | InkLink (`PVInkLink`, secondary ink) | One per organization. Label: the mark, "via", the title. Not a Badge, not a Chip, not a new control |
| Organization mark | Recipe | Ship | Marks (`PVMark`, `PVMarkKey.subjectOrganization`) | 12pt, in the link's ink (template image) |
| Title | Component | Ship | `PVTitleText` (`.rowLink`) | Name plain, label italic, ref mono; takes the link's ink |
| Role badges | Component | Ship | Badge (`PVBadge`) | Unchanged on a direct row; absent on a via row |
| Lifeline dot | Snowflake | Ship | `PersonTimelineLine` | Unchanged; a via row's dot is like every row's |

**Non-goals.** No new kit component. No second row style. No filter. No badge for "via". No change to the lifeline, the markers or the folds.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-12's plan record it, and S17-12's plan moves from `Blocked — on board S17-D7` to `Planned`. When S17-12 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
