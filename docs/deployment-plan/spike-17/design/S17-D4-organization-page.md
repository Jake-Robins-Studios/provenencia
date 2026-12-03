# S17-D4 — Organization page

**Kind:** Claude Design board (**new view**: the Organization page, drawn from the Place page's frames. Not a rethink of the Place page; its frames stay as they are)
**Spike:** Provenencia Spike 17, slice 4
**View:** the Organization page (a Conclusion record page)
**Implements later as:** PR **S17-08**
**Board:** [GYWA3UhA4BfxfXAg8Bn4FM](https://claude.ai/artifact/GYWA3UhA4BfxfXAg8Bn4FM) (agreed 2026-12-03)
**Review:** with the plan, in [`../prs/S17-08-organization-page.review.md`](../prs/S17-08-organization-page.review.md)
**Depends on:** S17-07 (landed #1127): organizations promote; S17-14 (landed #1122): the shared header's research label slot; S17-D2 (archived): the organization mark and plum kind colors
**Related:** working rule "The Organization page is a placeholder" in [`../deployment-plan.md`](../deployment-plan.md#conclusions-and-pages); [`../organizations.md`](../organizations.md); the Place page board [WTfDyrGRH2PEtXyhY2KJtt](https://claude.ai/artifact/WTfDyrGRH2PEtXyhY2KJtt) (S17-D9's Place frames); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is a **new view** composed from existing frames: start a new board for the Organization page, and copy the Place page's header and Details section from the Place board linked above as its starting point. Do not change the Place frames.

## 1. Objective

A researcher who promotes a census household needs somewhere to open it. This board draws the **Organization page**: the record page a promoted organization opens on from its card on an Evidence graph. It is a placeholder, like the Place and Event pages: the shared header, the organization's type under its title, and a Details section with its two Properties, each opening the provenance sheet. Nothing else.

**What stays.** The shared Conclusion page header every kind uses: thumbnail at the left, title, the kind's line under the title, and the right column with the research label slot, the ref and the member count. The Details section and its rows, and the provenance sheet they open, exactly as on the Place page. The title rule. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Organization | A group people belong to: a household, a regiment, a company, a church. A Conclusion, like a Person, Event or Place, with a ref such as `ORG-5HS2K` |
| Organization name | Text, as a record gives it ("Smith", "Royal Air Force"). Several names may be kept ("Smith", "Smith family"); all are listed. A record may name none: an unnamed household is common |
| Organization type | One term: Military, Household, Company, Government, Religious, Club or society, School, Medical, Charity or nonprofit, or one the researcher added. Two records may disagree; the row then reads mixed, as any reconciled row does |
| Title rule | The page is titled by its first kept name; with no name, by its research label in italic; with neither, by its ref in mono. Same rule as every Conclusion page |
| Member count | "4 members": the records filed onto the organization, as on every Conclusion page. Not the people in a household |
| Kind look | The organization mark and plum kind colors (S17-D2): the header thumbnail shows the organization mark, drawn as the Place page draws its mark when it has no picture |
| Pictures | An organization has no picture Property. The page has no Pictures section, and the thumbnail is always the mark |

### 2.1 What this board is not

- The Organizations list and its sidebar row (S17-09, S17-D5).
- Members, affiliations, events or a household's dwelling on the page. The members list is refused for this spike ([later](../../../ideas/organizations-later.md)).
- Organization search (S17-10).
- An editor for the name or type. Values come from records; the research label is the header's own (S17-14).
- An organization period, `part_of` or a successor.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-08** | OP-1 – OP-5, OP-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| OP-1 | **Header.** The shared Conclusion page header. Thumbnail: the organization mark, drawn as the Place page draws its mark with no picture. Title: the first kept name ("Smith"); with no name, the research label in italic ("the Smith household"); with neither, the ref in mono. The right column is the shared one: research label slot, ref, member count |
| OP-2 | **Type under the title.** In the slot where the Place page shows its parent chain, one line: the organization's type ("Household"), in the chain's face. When records disagree, the line shows the leading type and the Type row shows the mixed state. With no type recorded, the line reads "No type recorded", muted, as the Place page's "No parent place recorded" |
| OP-3 | **Details.** The Place page's Details section with two rows: **Names** (every kept name, as the Place page's Names row lists toponyms; "No names recorded" when none) and **Type** (the kept type, mixed when records disagree; "No type recorded" when none). Each row with records opens the provenance sheet, as on every Conclusion page |
| OP-4 | **Nothing else.** No Pictures section, no relationship sections, no section switcher, no members, no actions beyond the header's research label |
| OP-5 | **States.** Loading, a failed read with Try again, and a refresh behind the page are the shared page's own: draw none of them again unless the Organization page arranges them differently. An organization that is merged or deleted while open leaves the page with the shared notice "This record no longer exists. It may have been merged into another." |
| OP-W1 | **Wide.** The page keeps the Place page's Wide arrangement: the header band and the Details column keep their Regular measure, centered, with the gutters outside. No second column: the page has nothing to add beside Details |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Organization page | Header band over the Details section | The same band and section at their Regular measure, centered | Nothing moves: the page has one column of content (rule 1) |

---

## 5. Suggested frames

Draw the pane only; no app sidebar.

| Frame | Shows |
| --- | --- |
| `op-1a` | Regular, 1102 × 900: the Smith household, `ORG-5HS2K`, 4 members, named "Smith" and "Smith family", type Household, no research label. Details: Names lists both, Type reads Household |
| `op-1b` | Wide, 2296 × 1440: the same page |
| `op-2` | Regular: an unnamed household with the research label "the Smith household" (title in italic, label slot filled), Names "No names recorded", type Household |
| `op-3` | Regular: an organization titled by its ref, no label, no type: the type line "No type recorded", both rows empty |
| `op-4` | Regular: the Royal Air Force, type mixed (Military and Government records): the line under the title reads "Military", and the Type row's provenance sheet is open |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Conclusion page | Snowflake | Ship | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailPage` | The shared shell every kind configures. No Organization page type |
| Header | Snowflake | Ship | `ConclusionDetailPage.swift` `ConclusionDetailHeader` | Thumbnail, title, the kind's line, the right column with the research label slot (S17-14) |
| Thumbnail | Component | Ship | Thumbnail (`PVThumbnail` through `CachedThumbnail`) | The organization mark; no image |
| Title | Component | Ship | `PVTitleText` | Name plain, label italic, ref mono |
| Type line | Snowflake | Ship | `ConclusionDetailTextLine`, the Place page's chain line (`PlaceDetailChain`) made shared by S17-08 | Same face: italic small body, muted when nothing is recorded. Reuse, not a second line style |
| Details section | Snowflake | Ship | `ConclusionDetailPage.swift` `ConclusionDetailDefaultPageSections`, `ConclusionDetailRowsSection` | Section header "Details" over the rows |
| Value row | Recipe | Ship | `ReconciledValueRow` | Names and Type; mixed badge from the kit |
| Provenance sheet | Recipe | Ship | ProvenanceSheet (`PVProvenanceSheet`) | Opened from a row |
| Mark | Recipe | Ship | `PVMarkKey.subjectOrganization` | S17-D2's mark |

**Non-goals.** No new kit component. No members or events. No Pictures section. No per-kind header. No action buttons.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-08's plan record it, and S17-08's plan moves from `Blocked — on board S17-D4` to `Planned`. When S17-08 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
