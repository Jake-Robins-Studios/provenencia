# S17-D10 — Promote page: the research label field on a row

**Kind:** Claude Design board (**enhancement** of the Promote page: add a research label field on a row whose record would be titled by its ref, to the existing frames)
**Spike:** Provenencia Spike 17, slice 6
**View:** the Promote page
**Implements later as:** PR **S17-15**
**Board:** the Promote board, https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj — agreed 2026-12-04. Frames `pl-1a`, `pl-1b`, `pl-2`, `pl-2a`–`pl-2c`, `pl-3`, and the by-function turn's `rl-1`, `rl-1a`–`rl-1c`, `rl-2`, `pg-1`, `pg-1W`, `nd-3`, `nd-5`. The board moved the field onto the row line and shortened the visible sentence; PL-1 and PL-2 below record that
**Review:** with the plan, in [`../prs/S17-15-promote-label-field.review.md`](../prs/S17-15-promote-label-field.review.md)
**Depends on:** S17-14 (landed [#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122)): the research label, its copy and the page header's dialog; S17-07 (landed [#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127)): the Organizations section; S18-04 (landed [#1093](https://github.com/Jake-Robins-Studios/provenencia/pull/1093)): Done holds a leave while it saves
**Related:** working rules "Promote's label prompt reads the title rule" and "The app calls a handle's label a research label" in [`../deployment-plan.md`](../deployment-plan.md#working-labels); [`../working-labels.md`](../working-labels.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

## 1. Objective

A census household is rarely named in a record, and neither is "the mother" on a baptism. When the researcher promotes such a card to a new record, the record has no name and is titled by its ref (`ORG-5HS2K`) everywhere. This board draws a **research label field** on the Promote row, so the researcher can name the record as it is promoted: "the Smith household", "Mother of James". The label is saved with Done, with the rest of the page.

**One rule on every kind.** The field shows on a row exactly when the record the row promotes to would otherwise be titled by its ref. That is the title rule itself: a recorded name titles a record, else its research label, else its ref. A row whose card brings a name, or whose target already has a name or a research label, shows no field. The field is the same on every kind's row; only its sentence names what is missing.

**What stays.** The page header, the column grid, each row's kind tile, name and ref, the target menu, the badges, the captions and warnings, the connection subrows, the anchor rows, the footer and Done. Nothing on this board is a new kit component.

This is an **enhancement** of the Promote frames: add the field and its states to the existing page. Do not draw a second page.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Research label | The researcher's own name for a record. Optional, one per record, one line of text, trimmed when saved. Not evidence: it has no Citation and never reads as a recorded name. Lists, search and page titles draw it in italic. The app calls it a "research label" (S17-14) |
| Card label | The Evidence graph card's own label ("the Smith household" on the card). It titles the card and the Promote row, never the record. The field does not start from it: it starts empty |
| When a row shows the field | The row's target is **New**, and the card brings no name for its kind; or the target is an existing record titled by its ref, and the card brings no name. Never on Skip, on a row with no target yet, or on an already-promoted (anchor) row |
| "Brings a name" | A person card with a name; a place card with a toponym; an organization card with an organization name; an event card with a recorded name, a person in a subject role, an event type or a place. An event with a type is titled "Unspecified baptism" or "Baptism of Mary Smith", so it never asks |
| The sentence | Names what is missing for the kind: "This person has no name.", "This event has no name, people, type or place.", "This place has no toponym.", "This organization has no organization name." |
| Changing the target | The field follows the target: it appears and disappears as the researcher picks New, a record or Skip. What was typed is kept while it is hidden and comes back with the field |
| Done | Saves every label still shown, in the same save as the rest of the page. An empty field saves nothing: the record is titled by its ref, as today. A label never replaces a research label a record already has |
| Cancel and leaving | Cancel saves nothing. Leaving the page with typed text asks the window's existing leave question, which counts it as a Promote decision |

### 2.1 What this board is not

- The Conclusion page header's label editor (S17-14, already built).
- A label on an already-promoted (anchor) row: its record's page edits it.
- Prefilling the field from the card label.
- A dismiss control, a "required" mark, or a toast for the label.
- Event titles with the research label first (S17-19, no chrome).
- A change to the target menu, the record search, the captions, the warnings or the connection subrows.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-15** | PL-1 – PL-7, PL-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| PL-1 | **The field.** A row that shows it holds one small kit Input in the row's free slot, right of the target menu, on the row's own line, so the row is no taller; the Input fills the slot up to 340 pt, with the kind's example as its placeholder, and a help icon after it whose tooltip reads "Your own name for this record. It titles the record until a source names it, and is never read as evidence." The section's column header names the slot "Research label", beside On this Source and Promotes to, only in a section with a row that shows the field. The row's columns, its target menu and its badges do not move |
| PL-2 | **What is missing, per kind.** After the row's ref, in italic: "· no name" (person), "· no name, people, type or place" (event), "· no toponym" (place), "· no organization name" (organization). The full sentence is the Input's spoken label: "This person has no name. Add a research label?", "This event has no name, people, type or place. Add a research label?", "This place has no toponym. Add a research label?", "This organization has no organization name. Add a research label?". Placeholders: "e.g. Mother of James", "e.g. The Smith wedding", "e.g. The family farm", "e.g. The Smith household" |
| PL-3 | **A new household.** On the 1901 census graph, the Smith household row (italic card label "the Smith household", `COR-5HS2K`) set to New Organization shows the field, typed "the Smith household". The four named People rows, the Residence event (it has a type) and 12 Mill Lane (it has a toponym) show none |
| PL-4 | **Following the target.** A nameless person card ("the mother", `COR-8XW3D`) whose target is `PER-7KQ2M`, a record titled by its ref, shows the field. Picking New keeps it, with what was typed. Picking a record titled by its research label (*Mother of James* over `PER-3JD9R`) or by a name hides it. Picking Skip hides it. Picking New again shows it with the typed text |
| PL-5 | **Empty by default.** The field starts empty, with no required mark and no dismiss. An empty field promotes as today |
| PL-6 | **Saving.** While Done saves, the field is disabled with the rest of the page. A failed save keeps the typed text |
| PL-7 | **Leaving.** Leaving with typed text asks the existing leave question; a typed label counts as one Promote decision ("1 Promote decision") |
| PL-W1 | **Wide.** No arrangement change: the page keeps its measure and is centered, as today; the field keeps its 340 pt maximum in the wider slot |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Promote page | Sections stacked, rows at the page's measure; the field in the row's free slot | The same column, centered; the field at its 340 pt maximum | Nothing |

---

## 5. Suggested frames

| Frame | Requirement | Shows |
| --- | --- | --- |
| `pl-1a` | PL-1, PL-2, PL-3, PL-5 | The 1901 census graph's Promote page with the rest mapped, Regular 1102 × 900: People (four named rows), Events (Residence, 1901), Places (12 Mill Lane, Leeds), Organizations (the Smith household on New Organization with its field in the typed state, "the Smith household", and its five connection subrows; `pl-3` shows it empty) |
| `pl-1b` | PL-W1 | The same at Wide 2296 × 1440 |
| `pl-2` | PL-4 | The People section of a baptism graph: "the mother" on `PER-7KQ2M` with the field; beside it, as variants of that one row only: on New (field, text kept), on *Mother of James* (no field), on Skip (no field) |
| `pl-3` | PL-2, PL-6, PL-7 | The field alone, as a labeled section: empty, typed, focused, disabled while saving; the four sentences; the leave question naming "1 Promote decision" |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Research label field | Component | Ship | Input (`PVInput`, size small) and Help icon (`PVHelpIcon`, `info`) | In the row's free slot; the sentence is the Input's spoken label. Not a Field, a new control, a Callout or a TextArea |
| Row | Snowflake | Extend | `macos/App/Features/Promote/PromoteView.swift` `PromoteAlignmentRow`, the page's column headers | The field in the free slot; "· no …" after the ref; the "Research label" column header in a section with a field |
| Target menu | Component | Ship | Select (`PVSelect`) with `PromoteTargetMenuRow` | Unchanged; picking a target shows or hides the field |
| Leave question | Recipe | Ship | The window's leave confirm (`workspaceLeaveConfirm`, `PVDiscardGate`) | Unchanged copy; a typed label counts as a decision |
| Done and Cancel | Component | Ship | Button (`PVButton`) in the page footer | Unchanged |

**Non-goals.** No new kit component. No per-kind field, badge or caption. No toast. No inline Save for the label: Done saves it.

---

## 7. Handoff

When the board is agreed: the Board line here, [`README.md`](README.md) and S17-15's plan record it and the frame names, and S17-15's plan moves from `Blocked — on board S17-D10` to `Planned`. When S17-15 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
