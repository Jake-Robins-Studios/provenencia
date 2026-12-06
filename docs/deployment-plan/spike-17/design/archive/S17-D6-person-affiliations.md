# S17-D6 — Person page: Affiliations

**Kind:** Claude Design board (**enhancement** of the Person page board: an Affiliations block added below the rows of the Vitals section. The header, the section switcher and every other section stay as they are)
**Spike:** Provenencia Spike 17, slice 5
**View:** the Person page, Vitals section
**Implements later as:** PR **S17-11**
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), `Person Detail - Vitals`, frames `af-1a`–`af-4` (agreed 2026-12-05)
**Review:** with the plan, in [`../prs/S17-11-person-affiliations.review.md`](../prs/S17-11-person-affiliations.review.md)
**Depends on:** S17-08 (landed [#1134](https://github.com/Jake-Robins-Studios/provenencia/pull/1134)): the Organization page a row opens; S17-D2 (archived): the organization mark and plum kind colors; S17-D5 (archived): the Organizations list row, whose title and type line a row here reads like
**Related:** working rule "Affiliations is a block on the Person page's Vitals section" in [`../deployment-plan.md`](../deployment-plan.md#conclusions-and-pages); [`../organizations.md`](../organizations.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is an **enhancement**: add the Affiliations block to the Person page's existing Vitals frames. Do not start a second Person page, and do not change the header, the switcher or the other sections.

## 1. Objective

A researcher who connects a person to a household, a regiment or an employer needs to see it on the person's page. This board adds **Affiliations** to the Person page: a block on the Vitals section, below its rows, with one row for each organization the person is a member of. A row names the organization, its type, the person's role in it and the membership's dates, and opens the Organization page.

**What stays.** The Person page header, the section switcher (Vitals, Family, Timeline, Gallery, Sources) and the Vitals rows exactly as they are. Affiliations is not a new switcher segment. The organization's title rule and type wording are the Organizations list's. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Membership | A person belongs to an organization through a membership: a role and dates. A census household, a regiment, an employer and a congregation are all memberships |
| Organization title | The organization's first kept name ("Smith"); with no name, its research label in italic ("the Smith household"); with neither, its ref in mono (`ORG-5HS2K`). The rule every Conclusion title follows |
| Organization type | One term: Household, Military, Company, Government, Religious, Club or society, School, Medical, Charity or nonprofit, or one the researcher added. It may be unrecorded |
| Role | The person's role in the organization: Member is the one seeded role; researchers add their own (Sergeant, Treasurer). A change of role is a second membership, so one organization can have two rows |
| Dates | The membership's dates as records give them: one date ("1 Mar 1917"), a span ("1917–1919"), or "as of" a record's day ("as of 1901"). Census memberships are usually "as of". Often none |
| Scale | Most people have none to three memberships. A heavy case has 20 |
| Kind look | The organization mark in plum (S17-D2), as on the Organizations list and the Organization page |

### 2.1 What this board is not

- The household line, "Also in this household: Mary (as of 1901), John (as of 1911)" (S17-13, its own brief S17-D8).
- Organization events on the Timeline, marked via the organization (S17-12, S17-D7).
- Adding, editing or ending a membership from the Person page. Memberships come from records.
- A switcher segment for Affiliations, or Affiliations on the Event, Place or Organization page.
- Members on the Organization page (refused for this spike).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-11** | AF-1 – AF-6, AF-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| AF-1 | **Where.** On the Vitals section, below the Vitals rows: a section header "Affiliations" with the count of rows in the header's meta ("3"), as the Gallery section shows its count, then the rows. A person with no membership shows no Affiliations header and no rows: Vitals looks as it does today |
| AF-2 | **Row.** One row per membership. At the left, the organization mark in its plum tint, in a small thumbnail. Then two lines: the organization's title (name plain, research label italic, ref mono), and under it the facts line "Household · Member · as of 1901": type, role, dates, joined by a middle dot. A part that is not recorded is left out with its dot ("Member · as of 1901"; "Household"); with none of the three, the row has the title alone. A trailing chevron. The whole row is one button that opens the Organization page |
| AF-3 | **Order.** Rows are in date order, earliest first, by each membership's earliest date. Undated memberships come last. Rows with the same date go by organization title |
| AF-4 | **Two roles.** A person who was a Private and then a Sergeant in one regiment has two rows, one per role, each with its own dates |
| AF-5 | **Many rows.** Every membership is listed; there is no fold or Show more. 20 rows stack in the page's scroll |
| AF-6 | **States.** Affiliations has no loading, error or refreshing state of its own: it arrives with the Vitals rows and the page's own states cover it. Back from an Organization page returns the keyboard to the row it was opened from |
| AF-W1 | **Wide.** Vitals keeps its Wide arrangement: one column at its Regular measure, centered. Affiliations stays below the rows in that column at the same measure. No second column: Vitals has nothing to put beside it |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Person page, Vitals | Header band, switcher, Vitals rows, Affiliations below them | The same, at the Regular measure, centered | Nothing moves (rule 1: the section has one column of content) |

---

## 5. Suggested frames

Draw the pane only; no app sidebar. Extend the existing Vitals frames of the Person board.

| Frame | Shows |
| --- | --- |
| `af-1a` | Regular, 1102 × 900: Mary Smith, born 1905. Vitals rows as today, then Affiliations (count "3"): "the Smith household" (italic, research label) · "Household · Member · as of 1911"; "Smith" · "Household · Member · as of 1901"; "St Mary's Church" · "Religious · Member". Scrolled so the block is in view |
| `af-1b` | Wide, 2296 × 1440: the same page |
| `af-2` | Regular: John Smith, 1895–1970: "Royal Air Force" · "Military · Private · 1917–1918", "Royal Air Force" · "Military · Sergeant · 1918–1919", an organization titled by its ref `ORG-7QW3D` with no type, role or dates (title alone) |
| `af-3` | Regular, part of the page: a person with no membership. Vitals rows end the page; no Affiliations header |
| `af-4` | The row alone, in its states: rest, hover, keyboard focus, pressed |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Person page, Vitals section | Snowflake | Ship | `macos/App/Features/Conclusions/PersonDetailView.swift` `PersonDetailSections` | Affiliations is drawn below `ConclusionDetailRowsSection`, in the same column |
| Section header | Component | Ship | SectionHeader (`PVSectionHeader`) | "Affiliations", the count in its meta slot, as the Gallery section's header shows its count |
| Affiliation row | Snowflake | New | `PersonAffiliationRow` in `macos/App/Features/Conclusions/PersonAffiliationsSection.swift` *(new)* | One button: thumbnail, title, facts line, chevron. Composes the kit pieces below; feature-private, not a kit component. Built like the Place page's related-place row (`PlaceRelationshipRow`), with a thumbnail |
| Thumbnail | Component | Ship | Thumbnail (`PVThumbnail`) | The organization mark (`PVMarkKey.subjectOrganization`), no image |
| Title | Component | Ship | `PVTitleText` | Name plain, label italic, ref mono |
| Facts line | Snowflake | Ship | `ConclusionListTextLine` | The Organizations list row's second line, one line, truncated; parts joined by the one " · " join |
| Chevron | Component | Ship | Icon (`PVIcon(.chevronForward)`) | As on the related-place row |
| Focus ring | Component | Ship | `PVFocusRingButtonStyle` | Keyboard focus on the row |

**Non-goals.** No new kit component. No switcher segment. No empty state. No fold. No action on a row but open. No household line.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-11's plan record it, and S17-11's plan moves from `Blocked — on board S17-D6` to `Planned`. When S17-11 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
