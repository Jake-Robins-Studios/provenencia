# S17-D3 — Promote page: the organizations section

**Kind:** Claude Design board (**enhancement** of the Promote page: add an Organizations section and its rows to the existing frames)
**Spike:** Provenencia Spike 17, slice 4
**View:** the Promote page
**Implements later as:** PR **S17-07**
**Board:** the Promote board, https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj — agreed 2026-12-03; landed in S17-07 [#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127) (frames `po-1a`, `po-1b`, `po-2`, `po-3`)
**Review:** with the plan, in [`../prs/S17-07-promote-organizations.review.md`](../../prs/S17-07-promote-organizations.review.md)
**Depends on:** S17-04 (landed #1110): the organization kind, its color set and mark, both bridges and their marks, and the organization copy the page reads
**Related:** working rule "Organizations promote like places" in [`../deployment-plan.md`](../../deployment-plan.md#conclusions-and-pages); [`../organizations.md` § Promote](../../organizations.md#promote); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

## 1. Objective

A census household now goes on an Evidence graph as an organization (S17-04). This board draws what the Promote page shows when the researcher promotes that graph: an **Organizations** section, after Places, whose rows read exactly like a place's. The 1901 Smith household promotes to a new organization. On the 1911 census graph, Promote suggests the existing household for that graph's Smith household, and its memberships file with it.

**One rule on every kind.** The Organizations section is the same section, row, target menu, connection subrows and anchor row the other kinds use. Nothing on this board is a new component, and nothing is drawn only for organizations.

**What stays.** The page header, Map the rest, the column labels, the footer and Done, every existing section and row state. Each kind's colors and marks are S17-D1's and S17-D2's.

This is an **enhancement** of the Promote frames: add the organization section and its states to the existing page. Do not draw a second page.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Organization | A fourth kind of Subject beside person, event and place: a household, a regiment, an employer. Plum color set and the organization mark (S17-D2). Its Properties are Organization name (text, several allowed) and Organization type (Household, Military, Company …) |
| A row's name | The Subject's Organization name; with none, its working label from the graph ("the Smith household"); with neither, its ref (`COR-5HS2K`) |
| A promoted organization | A record with an `ORG-` ref (`ORG-5HS2K`). Until the Organization page lands (S17-08), the app has no title for it: it is shown by its ref alone (PO-4) |
| How a household is suggested | By a matching Organization name, or through its members: when two or more of its members promote onto the same people as the existing household's members, it is drafted onto that record. With one shared member, or a name that only partly matches, the existing household is offered in the menu but not drafted |
| Why a row was suggested | The existing caption: "via Ellen Smith → PER-7KQ2M (Member)" when a member brought it |
| Bridges | A Membership (person to organization, role and dates) and an Organization participation (organization to event). Both show as connection subrows under their rows, with their own marks, as a participation does today |
| Targets | The existing menu: suggested records, "New Organization", "Skip — not promoted yet", "Find another record…". Find searches organizations; until organizations are searchable (S17-10) it finds none and says "No organizations match “Smith”" |
| Map the rest | Its hint now names all four kinds: "Adds a row for every other person, event, place and organization on this Evidence graph" |

### 2.1 What this board is not

- The Organization page, or opening a promoted organization (S17-08).
- A name or type for a promoted organization in the menu or anchor rows (S17-08 sends it).
- Organization search results (S17-10).
- The label field on a row (S17-15, S17-D10).
- The Evidence graph's promoted organization card footer: it is every kind's footer, already drawn on the Evidence graph board.
- A new row state, badge, caption or menu entry for organizations.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-07** | PO-1 – PO-6, PO-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| PO-1 | **The section.** An Organizations section after Places, with the section header "Organizations" and its count, as the other sections. It shows only when the page has an organization row |
| PO-2 | **A new household.** Row for "the Smith household" (italic, its working label) with `COR-5HS2K` under it, the plum kind tile with the organization mark, and the target "New Organization". Its subrows: four Memberships (Ellen, John, Mary and Ann Smith, "Promotes on Done") and one Organization participation (Residence, 1901, "Promotes on Done") |
| PO-3 | **A suggested household.** On the 1911 graph: the target is the existing record, shown as `ORG-5HS2K` alone, with the caption "via Ellen Smith → PER-7KQ2M (Member)". The open menu lists `ORG-5HS2K` (organization mark, ref only), New Organization, Skip, Find another record… |
| PO-4 | **A record titled by its ref shows its ref once.** Any record the app titles by its ref, or has no title for (a promoted organization until S17-08, an unnamed person with no label), shows its ref alone in the target cell, a menu entry and an anchor row's target: in mono, with no title line, never the ref twice. A record whose title is its research label shows the label in italic over its ref, as today |
| PO-5 | **Promoted earlier.** An anchor row for a household promoted on an earlier visit: name, `COR-` ref, target `ORG-5HS2K`, "promoted earlier" |
| PO-6 | **Map the rest.** The hint reads "Adds a row for every other person, event, place and organization on this Evidence graph" |
| PO-W1 | **Wide.** No arrangement change: the page keeps its measure and is centered, as today |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Promote page | Sections stacked, rows at the page's measure | The same column, centered | Nothing: the section joins the stack |

---

## 5. Suggested frames

| Frame | Requirement | Shows |
| --- | --- | --- |
| `po-1a` | PO-1, PO-2, PO-6 | The 1901 census graph's Promote page, Regular 1102 × 900: People (four rows), Events (Residence, 1901), Places (12 Mill Lane, Leeds), Organizations (the Smith household, New Organization, its five subrows) |
| `po-1b` | PO-W1 | The same at Wide 2296 × 1440 |
| `po-2` | PO-3, PO-4 | The 1911 graph: the Smith household drafted onto `ORG-5HS2K` with its via caption; the menu open |
| `po-3` | PO-5 | The Organizations section with one anchor row |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Section header | Component | Ship | SectionHeader (`PVSectionHeader`) | "Organizations" and its count, as every section |
| Row | Snowflake | Ship | `macos/App/Features/Promote/PromoteView.swift` `PromoteAlignmentRow` | The same row every kind uses |
| Kind tile | Snowflake | Ship | `PromoteView.swift` `PromoteKindTile` | Plum line and organization mark, from the kind's color set |
| Target menu | Component | Ship | Select (`PVSelect`) with `PromoteTargetMenuRow` | A record with no title: the ref alone (PO-4) |
| Find another record | Component | Ship | ComboBox (`PVComboBox`) in `PromoteRecordSearch` | Its existing no-matches line |
| Connection subrows | Snowflake | Ship | `PromoteView.swift` `PromoteConnectionSubrows` | Membership and Organization participation marks from S17-D2 |
| Anchor row | Snowflake | Ship | `PromoteView.swift` `PromoteAnchorRow` | Ref alone in the target (PO-4) |
| Via caption | Snowflake | Ship | `PromoteView.swift` `PromoteUpdatedCaption` / the row caption | The existing caption, with the membership role |

**Non-goals.** No new kit component. No organization-only row, badge, caption or menu entry. No Open action on Promote.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-07's plan record it and the frame names, and S17-07's plan moves to `Planned`. When S17-07 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
