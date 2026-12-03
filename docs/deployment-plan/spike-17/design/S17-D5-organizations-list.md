# S17-D5 — Organizations list and sidebar entry

**Kind:** Claude Design board (**new view**: the Organizations list, drawn from the Places list's frames; **enhancement** of the sidebar: one row added to Conclude)
**Spike:** Provenencia Spike 17, slice 4
**View:** the Organizations list (with its row in the workspace sidebar)
**Implements later as:** PR **S17-09**
**Board:** [L4zFfXCqrjspxaHvfbiR5k](https://claude.ai/artifact/L4zFfXCqrjspxaHvfbiR5k) (agreed 2026-12-03)
**Review:** with the plan, in [`../prs/S17-09-organizations-list.review.md`](../prs/S17-09-organizations-list.review.md)
**Depends on:** S17-08 (stacked under S17-09): the Organization page a row opens; S17-D4: that page's type line; S17-D2 (archived): the organization mark
**Related:** working rule "Organization is a fourth primary kind, and kinds are data" in [`../deployment-plan.md`](../deployment-plan.md#kinds-and-vocabulary); [`../organizations.md`](../organizations.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is a **new view** composed from existing frames: start a new board for the Organizations list, and copy the Places list (the shared Conclusion list page) as its starting point. Do not change the Persons, Events or Places list frames.

## 1. Objective

Promoted organizations need a home the researcher can browse: the 1901 Smith household, the 1911 Jones household, the Royal Air Force. This board draws the **Organizations list**, the fourth Conclude list after Persons, Events and Places, and its **sidebar row**. It is the shared Conclusion list page with one row per organization: its mark, its title, its type on the second line and its ref. A row opens the Organization page (S17-D4).

**What stays.** The shared list page's chrome: page title, the count meta in the header, the row anatomy, the empty state, the skeleton while loading, the failed-read Callout, Updated and selection. The sidebar's anatomy: Source at the top, Conclude under it, Configure at the bottom, a count on each research row. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Organization | A Conclusion: a household, a regiment, a company. Ref `ORG-…`. Created by Promote from an Evidence graph card |
| Title | First kept name; with none, the research label in italic; with neither, the ref in mono. The title rule every list uses |
| More names | An organization may keep several names ("Smith", "Smith family"): the row shows the first and the list's "+N" badge for the rest, as the Places list does |
| Type | One term (Household, Military, Company, …, or the researcher's own). Shown as the row's second line |
| Order | By title, ignoring case and accents; rows titled by their ref last, by ref. The same title order as the Places list ("by name") |
| Size | Up to about 2,000 organizations in a catalog, mostly households from several census years |
| Count | The sidebar row's count is the number of organizations, as Places counts places |

### 2.1 What this board is not

- The Organization page itself (S17-D4).
- Search, filters, grouping by type or by Source, or a type column.
- Creating an organization from the list: organizations come from Promote.
- Members or affiliations in a row.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-09** | OL-1 – OL-6, OL-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| OL-1 | **Sidebar row.** Conclude lists Persons, Events, Places, then **Organizations**, with the organization mark and its count, as the other Conclude rows |
| OL-2 | **Page header.** Title "Organizations". Meta: "2 organizations · by name"; while a stale list reloads, "2 organizations · by name · refreshing", as the Places list |
| OL-3 | **Row.** The shared row: the organization mark as the thumbnail; the title by the title rule; the "+N" badge for extra names; the second line the type ("Household"), omitted when no type is recorded; the ref and Updated as every list |
| OL-4 | **Empty.** The shared EmptyState: "No organizations yet", and "An Organization is created when you promote an organization subject from a card on an Evidence graph. Promoted organizations appear here, by name." |
| OL-5 | **Open.** Clicking a row, or Return on the selected row, opens the Organization page. Back returns to the list with that row selected and the scroll kept |
| OL-6 | **States.** Loading and a failed read with Try again are the shared list page's: draw them only if the Organizations list arranges them differently |
| OL-W1 | **Wide.** As the Places list at Wide: the list fills the pane at every width, the selection and the clickable row running edge to edge (S16-67). No extra column |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Organizations list | Header over the rows, full pane width less gutters | The same, filling the pane, as every Conclusion list (S16-67) | Nothing moves: a row has nothing more to show |
| Sidebar | Not part of the pane | — | Draw the Conclude group's four rows on their own, as a small labeled section |

---

## 5. Suggested frames

Draw the pane only; draw the sidebar's Conclude group as a separate small section, not beside the pane.

| Frame | Shows |
| --- | --- |
| `ol-1a` | Regular, 1102 × 900: six organizations: "Jones" (Household), "Royal Air Force" (Military), "Smith" +1 (Household), "St Mary's" (Religious), the italic label "the Brown household" (Household), and `ORG-7QW3E` titled by its ref with no type (no second line), last |
| `ol-1b` | Wide, 2296 × 1440: the same list |
| `ol-2` | Regular: the empty state |
| `ol-3` | The sidebar's Conclude group: Persons 214, Events 388, Places 96, Organizations 6, Organizations selected |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| List page | Snowflake | Ship | `macos/App/Features/Conclusions/ConclusionListPage.swift` `ConclusionListPage` | The shared Conclude list; the Organizations list is one more configuration of it, not a new page |
| Row | Snowflake | Ship | `ConclusionListRow.swift`, `PVList` | Thumbnail, title, +N, second line, ref, Updated |
| Second line | Snowflake | Ship | `ConclusionListTextLine`, the Places row's chain line (`PlaceChainLine`) made shared by S17-09 | The type in the row's secondary face, not italic: it is a term, not a place |
| Title | Component | Ship | `PVTitleText` | Name plain, label italic, ref mono |
| +N badge | Component | Ship | Badge | Extra names |
| Empty state | Component | Ship | EmptyState (`PVEmptyState`) | Copy in OL-4 |
| Failed read | Component | Ship | Callout with Try again (`PVRetryCallout`) | The list page's own |
| Sidebar row | Component | Ship | `PVSidebarNav` item (`WorkspaceSidebarSections`) | Mark and count |
| Mark | Recipe | Ship | `PVMarkKey.subjectOrganization` | S17-D2's mark |

**Non-goals.** No new kit component. No type column, filter or grouping. No create button. No per-kind list page.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-09's plan record it, and S17-09's plan moves from `Blocked — on board S17-D5` to `Planned`. When S17-09 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
