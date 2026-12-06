# S17-D11 — Person page Vitals: Affiliations by organization and the Households block

**Kind:** Claude Design board (**enhancement** of the Person board's Vitals frames: the Affiliations row becomes one row per organization with a line per membership, and household memberships move to a Households block of their own above it. The header, the switcher, the Vitals rows and every other section stay as they are)
**Spike:** Provenencia Spike 17, slice 5
**View:** the Person page, Vitals section
**Implements later as:** PR **S17-21**
**Board:** — (not drawn yet). Extends the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Vitals`: frames `ab-1a`, `ab-1b`, `ab-2`, `ab-3`, `ab-4` replace S17-D6's `af-1a` – `af-3`; `af-4` (row states) stays
**Review:** with the plan, in [`../prs/S17-21-affiliations-by-organization.review.md`](../prs/S17-21-affiliations-by-organization.review.md)
**Depends on:** S17-D6 (archived): the Affiliations block and row this board regroups; S17-11 (landed [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167))
**Related:** working rules "Affiliations is a block on the Person page's Vitals section" and "Every organization obeys the simple rule; households are a registry exception" in [`../deployment-plan.md`](../deployment-plan.md#conclusions-and-pages); [`../organizations.md` § Households](../organizations.md#households); [`S17-D6`](archive/S17-D6-person-affiliations.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is an **enhancement**: change the Affiliations block on the Person page's existing Vitals frames, and add the Households block above it. Do not start a second Person page, and do not change the header, the switcher, the Vitals rows or the other sections. The S17-D6 frames `af-1a` – `af-4` are replaced by this board's frames where they show the same state (distill rule 1).

## 1. Objective

A researcher looking at a soldier who served in one regiment as a Private and then as a Sergeant today sees the regiment twice. A child in three census households sees them mixed with the parish and the employer. This board fixes both. **One row per organization**: its title, mark and type once, then one line per membership, the role and its dates. **Households get a block of their own**, "Households", above "Affiliations", with the same row; a household row does not repeat the type, because the heading already says it.

**What stays.** The Person page header, the section switcher and the Vitals rows. The row's mark, title wording, chevron, focus ring and button behavior from S17-D6. Each block hides when it has no rows. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Membership | A person belongs to an organization through a membership: a role and dates. A change of role is a second membership, so one organization can have several |
| Organization title | First kept name ("Smith"); with no name, its research label in italic ("the Smith household"); with neither, its ref in mono (`ORG-5HS2K`) |
| Organization type | One term: Household, Military, Company, Government, Religious, Club or society, School, Medical, Charity or nonprofit, or one the researcher added. It may be unrecorded |
| Which block | An organization of the seeded type Household goes under Households. Every other type, a researcher-added one, and an unrecorded type go under Affiliations. The engine decides; the board only draws the two blocks |
| Role | Member is the one seeded role; researchers add their own (Private, Sergeant, Treasurer). It may be unrecorded |
| Dates | One date ("1 Mar 1917"), a span ("1917–1918"), or "as of" a record's day ("as of 1901"). Often none |
| Scale | Most people have none to three organizations. A heavy case has 20 memberships; a household has one or two memberships per person |
| Kind look | The organization mark in plum (S17-D2), as on the Organizations list and the Organization page |

### 2.1 What this board is not

- The household line, "Also in this household: Mary (as of 1901), John (as of 1911)" (S17-13, its own brief S17-D8, which extends this board's household row).
- Organization events on the Timeline (S17-12, landed).
- Adding, editing or ending a membership from the Person page.
- A switcher segment for Households or Affiliations, or either block on another page.
- Merging two memberships' lines into one ("Private, then Sergeant, 1917–1919").

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-21** | AB-1 – AB-7, AB-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| AB-1 | **Two blocks, in this order.** On the Vitals section, below the Vitals rows: "Households", then "Affiliations". Each has a section header with its count of rows (organizations, not memberships) in the header's meta, as S17-D6 does. A block with no rows draws nothing, header included. A person with neither looks as Vitals does today |
| AB-2 | **One row per organization.** At the left, the organization mark in its plum tint, in a small thumbnail. Then: the organization's title (name plain, research label italic, ref mono); under it, in the Affiliations block, the type line ("Military"), left out when the type is unrecorded; then one line per membership. A trailing chevron. The whole row is one button that opens the Organization page |
| AB-3 | **Membership lines.** Each line is the role and that membership's dates, joined by a middle dot: "Private · 1917–1918". A part not recorded is left out with its dot ("Member"; "as of 1901"). A membership with neither shows no line. Lines are in date order, earliest first, undated last. All of an organization's lines are shown; there is no fold |
| AB-4 | **Household row.** In the Households block, the row has no type line: title, then the membership lines ("Member · as of 1901"). Otherwise it is the Affiliations row |
| AB-5 | **Row order.** In each block, rows are in date order by each organization's earliest membership; organizations with no dated membership come last; rows with the same date go by organization title |
| AB-6 | **Line style.** The type line and the membership lines are one style: the secondary caption line the S17-D6 row draws under its title, each line one line high and truncated at the row's width. The type is not set apart from the membership lines by anything but its position |
| AB-7 | **States.** No loading, error or refreshing state of its own: both blocks arrive with the Vitals rows. Back from an Organization page returns the keyboard to that organization's row, in whichever block it is. The row's states are S17-D6's `af-4` (rest, hover, keyboard focus, pressed) |
| AB-W1 | **Wide.** Vitals keeps its Wide arrangement: one column at its Regular measure, centered. Households, then Affiliations, stack below the rows in that column at the same measure. No second column: the two blocks are short and rarely the same length (user, 2026-12-06) |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Person page, Vitals | Header band, switcher, Vitals rows, Households, Affiliations | The same, at the Regular measure, centered | Nothing moves (rule 1: the section has one column of content) |

---

## 5. Suggested frames

Draw the pane only; no app sidebar. Replace the S17-D6 Vitals frames that show the same states.

| Frame | Shows |
| --- | --- |
| `ab-1a` | Regular, 1102 × 900: Mary Smith, born 1905. Vitals rows, then Households (count "2"): "Smith" · "Member · as of 1901"; "the Smith household" (italic) · "Member · as of 1911". Then Affiliations (count "1"): "St Mary's Church" · "Religious" · "Member". Scrolled so both blocks are in view |
| `ab-1b` | Wide, 2296 × 1440: the same page |
| `ab-2` | Regular: John Smith, 1895–1970, no household. No Households block. Affiliations (count "2"): "Royal Air Force" · "Military" · "Private · 1917–1918" · "Sergeant · 1918–1919"; an organization titled by its ref `ORG-7QW3D` with no type, role or dates (title alone) |
| `ab-3` | Regular, part of the page: a person whose only membership is a household. Households (count "1") and no Affiliations header |
| `ab-4` | Regular, part of the page: a person with no membership. Vitals rows end the page; neither header |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Person page, Vitals section | Snowflake | Ship | `macos/App/Features/Conclusions/PersonDetailView.swift` `PersonDetailSections` | The two blocks are drawn below `ConclusionDetailRowsSection`, in the same column, Households first |
| Block (Households, Affiliations) | Snowflake | Extend | `PersonAffiliationsSection` in `macos/App/Features/Conclusions/PersonAffiliationsSection.swift` | One view drawn once per block; its heading and whether its rows show the type come from the block, never from an organization type |
| Section header | Component | Ship | SectionHeader (`PVSectionHeader`) | "Households" / "Affiliations", the row count in its meta slot |
| Organization row | Snowflake | Extend | `PersonAffiliationRow` in the same file | S17-D6's row with a type line and a stack of membership lines under the title |
| Thumbnail | Component | Ship | Thumbnail (`PVThumbnail`) | The organization mark (`PVMarkKey.subjectOrganization`), no image |
| Title | Component | Ship | `PVTitleText` | Name plain, label italic, ref mono |
| Type line and membership lines | Snowflake | Ship | `ConclusionListTextLine` | The S17-D6 facts line, one per line; parts joined by the one " · " join |
| Chevron | Component | Ship | Icon (`PVIcon(.chevronForward)`) | As today |
| Focus ring | Component | Ship | `PVFocusRingButtonStyle` | Keyboard focus on the row |

**Non-goals.** No new kit component. No switcher segment. No empty state. No fold, of rows or of lines. No action on a row but open. No household line. No per-type styling: the two blocks differ only in heading and the type line.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-21's plan record it, and S17-21's plan moves from `Blocked — on board S17-D11` to `Planned`. When S17-21 lands, this brief moves to the spike's design archive. S17-D8 (the household line) extends this board's household row.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
