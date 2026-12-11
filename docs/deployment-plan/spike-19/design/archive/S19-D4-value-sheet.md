# S19-D4 — The value sheet from a card's row: a name or a date

**Kind:** Claude Design board (**enhancement** of the Evidence graph board: add the value sheet over the graph and the open row behind it; the S19-D3 card frames are unchanged)
**Spike:** Provenencia Spike 19, Slice 3 — Entry on the cards
**View:** the Evidence graph (a sheet over it, and the card's open row behind the sheet)
**Implements later as:** PR **S19-11**
**Board:** agreed 2026-12-11. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D4", frames `vs-1`, `vs-2a`, `vs-2b`, `vs-3`, `vs-4`, `vs-5`; its notes are the board's file "S19-D4 board decisions.md". The board decided: one sheet 520 pt wide, centred over the window, for the name and the date, the same header, footer and Negative checkbox on both, about 720 pt tall with five name parts so it does not scroll in a 900 pt pane; VS-1's mark a trailing "…" in faint mono on a name or date Property, none on a typed one; VS-6's stand-in, with no field, cursor or underline: "In the sheet" in faint italic for a new row, the value as it was ("abt. 1838") in muted regular type for an edit; Negative the kit's checkbox under the editor, left-aligned, in the sheet; Save on when the Full form holds a name or the date has at least one part; a failed save in a danger callout above the buttons; the name and date forms the kit's own, not redesigned. No gaps in the kit.
**Review:** with the plan, in [`../prs/S19-11-value-sheet.review.md`](../prs/S19-11-value-sheet.review.md)
**Depends on:** S19-08 (landed #1238), S19-09 (landed #1242), S19-10 (landed #1246): the card, its open row and its Negative checkbox as built from the S19-D3 board (frames `cd-1a` – `cd-9`)
**Related:** working rules "The row's key flow…", "The open row's draft is a `PVInlineDraft`", "One brief covers the whole card" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Complex values open a sheet"); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add the value sheet and the row behind it. Do not redraw the card, the canvas, the Citations control or the header. Do not redesign the name or date editor: they are shared forms, drawn on their own boards and used here as they are.

## 1. Objective

On a Subject card, a researcher adds a row by picking a Property and typing its value in the row (S19-D3). A **name** (John Henry Hale) or a **date** (abt. 1838) does not fit in a row: each has its own editor, which the app already uses elsewhere. This board draws the **value sheet**: picking a name or date Property in the row opens a sheet over the graph that holds that editor, with the cursor in its first field. Saving the sheet saves the row and opens a fresh Add property row on the same card, as a typed row does. A double-click on a saved name or date row opens the same sheet on its saved value.

**What stays.** The card and its rows as S19-D3 drew them. The name editor and the date editor as they are. Pictures open a different sheet (S19-D5).

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Row | One Observation: a Property and its value on one Subject, cited by the Citation selected in the Citations control ("Birth date: abt. 1838" on John Hale) |
| Name value | A full form as written ("John Henry Hale") and optional parts, each typed (Given, Surname, Suffix…), with Split to fill the parts from the form. The editor has a Form field, a Split button, a Parts list with Move up, Move down and Remove per part, Add part, and a "Stored as" summary |
| Date value | A point or a range; a qualifier (abt., bef., aft.); year, month and day on each side; time behind a link; Calendar and phrase behind "More". The editor sits in a sunken value box |
| Negative | A row can be negative: the record says this is not so ("NOT John Hale"). Names and dates can be negative; the open row's Negative checkbox (S19-D3 CD-18) has the same meaning |
| Card behind | The card stays on screen behind the sheet with its row open (§ 4, VS-6) |
| Save | One write. The card then shows the saved row and, for a new row, a fresh Add property row with the cursor in it |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Sheet title | The Property's name: "Birth date", "Name" |
| Sheet subtitle | The Subject's name: "John Hale" |
| Confirm, new row and edit | Save |
| Cancel | Cancel |
| Negative checkbox | Negative (VoiceOver help: "The record says this is not so"), the card's words |
| Discard question on Cancel or Escape with typing | The kit's "Discard changes?" confirm, its own words |
| A failed save | The engine's message in a danger Callout, as the Source date dialog shows it |

### 2.2 What this board is not

- The picture sheet (S19-D5), the Connect sheet (S19-D7).
- Any change to the name editor or the date editor themselves: fields, order, Split, parts, Stored as, time, Calendar.
- The card's rows, the property list's look, or the saved row's look: S19-D3 drew them, and a saved name or date row reads as S19-D3 `cd-1a` draws it.
- The Citation composer's New observation dialog, which keeps its own name and date fields until S19-16 removes it.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-11** | VS-1 – VS-8, VS-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| VS-1 | **The property list offers names and dates.** The open row's property list (S19-D3 CD-8) now lists name and date Properties too, in the same order rules. The board decides whether a Property that opens a sheet carries a mark in the list (a trailing ellipsis or a small icon), or none. Picture Properties are still not listed. Draw "bir" typed with Birth date highlighted. |
| VS-2 | **The name sheet.** Return on a name Property opens a sheet over the graph: § 2.1's title and subtitle, the name editor as it is, the Negative checkbox under it, Cancel and Save. The cursor is in the Form field. Save is off until the Form field holds a name. Draw it empty, and filled ("John Henry Hale", split into Given, Given, Surname). |
| VS-3 | **The date sheet.** Return on a date Property opens the same sheet with the date editor as it is, in its value box, and the Negative checkbox under it. The cursor is in the earliest Year. Save is off until the date is complete. Draw a point ("abt. 1838") and a range (1838–1840). |
| VS-4 | **One sheet, one width.** The name sheet and the date sheet are one sheet with one width (the board's choice) and the same header, footer and Negative checkbox; only the editor between them changes. The sheet does not scroll at 900pt tall with the name editor holding five parts. |
| VS-5 | **Saving and a failed save.** Save shows the kit's running state while the write runs. A failed save keeps the sheet open, everything typed kept, with the message in a danger Callout above the buttons. Draw the failure. |
| VS-6 | **The row behind the sheet.** While the sheet is open the card's row stays open in its value step: the Property's name as its title (S19-D3 CD-9), and in place of a field the board's quiet stand-in, one for a new row and one for an edit (the value line empty, faint words such as "In the sheet", or the value as it was); record the choice on the Board line. The card stays live (S19-D3 CD-13). Draw the card behind the name sheet for a new row, and behind the date sheet for an edit in the middle of a card. |
| VS-7 | **Leaving the sheet.** Cancel and Escape close the sheet; with something typed the kit asks "Discard changes?" first. For a new row the card's row goes back to its property step, the Property kept in the field and the cursor in it (S19-D3's Escape). For an edit the row closes, reading as it did. Draw the row after Cancel on a new row. |
| VS-8 | **After Save.** For a new row, the sheet closes, the saved row shows on the card ("BIRTH DATE abt. 1838"), and a fresh open row opens under it in its property step with the cursor in it (S19-D3 CD-10). For an edit, the row closes reading the new value. Draw the card after a new row's save. |
| VS-W1 | **Wide.** The sheet keeps its Regular width, centred over the window; the graph behind shows more cards. Nothing else changes at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph with the value sheet | The sheet centred over the window; the live card behind it | The same sheet at the same width; the canvas behind shows more cards | Nothing: a form keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): the S19-D3 board's John Hale card on Page 23, `CIT-7K2QM` selected; rows Age 42, Occupation Farmer, Birth date abt. 1838.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `vs-1` | VS-1 | The card alone: the open row's property list with "bir" typed, Birth date highlighted, Name below it |
| `vs-2a` | VS-2, VS-4, VS-6 | Regular pane 1102 × 900: the name sheet filled, over the graph, John Hale's card live behind it with the new row in its value step |
| `vs-2b` | VS-W1 | Wide pane 2296 × 1440: the same |
| `vs-3` | VS-3, VS-6 | Regular pane: the date sheet on an edit of Birth date (abt. 1838), the row open in the middle of the card behind it |
| `vs-4` | States (the sheet alone, one small section) | Name sheet empty with Save off (VS-2); date range (VS-3); Save running and a failed save with its Callout (VS-5); Negative on, on the name and the date sheet (VS-2, VS-3); the name sheet on an edit of a saved negative Name, Negative checked |
| `vs-5` | VS-7, VS-8 | The card alone: after Cancel on a new row (property step, "Birth date" kept); after Save on a new row (saved row, fresh open row) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The value sheet | Recipe | Ship | `PVFormDialog` through the graph's one `pvFormDialog` (`EvidenceGraphView`), as the New term sheet is | Short create or edit form. Not a second sheet presenter, not a custom panel |
| Name editor | Recipe | Ship | `NameValueEditorForm` (`macos/App/Features/Names/`) in a `PVValueBox`, as the composer's dialog hosts it | As it is: no new field, no reorder. Its ⌥↑ / ⌥↓ act on the part with the cursor (a behaviour fix, nothing drawn) |
| Date editor | Recipe | Ship | `DateValueEditorForm` (`macos/App/Features/Dates/`), which draws its own value box | As it is |
| Negative | Component | Ship | `PVCheckbox` with the card's words (`L10n.EvidenceGraph.rowNegative`) | The sheet is a SwiftUI form, so the kit's checkbox, not the canvas kit's |
| Save error | Component | Ship | `PVCallout` danger | As `SourceDateForm` (the Source date dialog) shows its error |
| Discard question | Recipe | Ship | The form dialog's own dirty confirm | Not a custom alert |
| The open row behind the sheet | Snowflake | Extend | `EvidenceCardOpenRowLayout` (S19-D3's open row) | The value step with no control; VS-6's stand-in |
| Property list's sheet mark | Snowflake | Extend, only if the board draws one | The canvas kit picker's option row (`GraphCanvasPickerView`) | VS-1's choice; no new kit piece |

**Non-goals.** No new kit component. No inline name or date field on the card. No change to the name or date editor's look.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line (the sheet's width, VS-1's mark or none, VS-6's stand-in, the Negative checkbox's place). S19-11's plan copies VS-1 – VS-8, VS-W1, the copy and the inventory, and moves from `Blocked — on board S19-D4` to `Planned`. When S19-11 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
