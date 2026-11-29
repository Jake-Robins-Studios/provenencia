# S15-D21 — Source page rows: the mark for a missing citation field

**Kind:** Claude Design board (**enhancement** of the Source page's Artifact rows S15-D14 left and the Evidence graph rows S15-D5 left: a row whose copy details leave a hole in its citation gains one mark that names the missing fields and opens its sheet there. Extend the existing frames; the rest of each row and of the page is unchanged)
**Spike:** Provenencia Spike 15, slice 9
**View:** the Source page: its Artifacts section (the rows) and its Evidence graphs section (the graph rows)
**Implements later as:** PR **S15-40**
**Board:** agreed 2026-11-29 (user). [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK): page *Artifacts*, section "S15-D21 · The mark for a missing citation field" (`d21-1a`, `d21-1b`, `d21-2`, `d21-3`, `d21-4`, `d21-4b`, `d21-5`, `d21-7`); page *Evidence graphs*, same section (`d21-6a`, `d21-6b`). Board decisions: the mark sits at the **foot of the row's text column** (under an Artifact's graph line; under a graph's ref, counts and description), the space a tall copy-details column leaves empty, and the copy-details column is unchanged; a row grows only when its text column is the taller one; a graph's spoken hint is "Opens its metadata"; the mark is the same for Required and Possibly required; the three names fit one line at Regular, so `d21-4b` draws a fourth to show the truncation
**Review:** with the plan, in [`../prs/S15-40-rows-mark-missing-field.review.md`](../prs/S15-40-rows-mark-missing-field.review.md)
**Depends on:** S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)) and [S15-D20](archive/S15-D20-boards-flag-needed-fields.md): every board flags an empty field its citation needs; S15-35 (landed [#824](https://github.com/Jake-Robins-Studios/provenencia/pull/824)) and [S15-D14](archive/S15-D14-source-page-artifacts.md): the Artifact rows and their copy-details column; S15-11 (landed [#834](https://github.com/Jake-Robins-Studios/provenencia/pull/834)) and [S15-D5](archive/S15-D5-evidence-graph-form.md): the graph rows' values column
**Related:** working rules "Boards flag needed fields; the engine decides the rows", "A format's fields are needed or used", "One metadata board" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw on the Artifact rows S15-D14 left on the Source Detail board (page *Source page*, row "Artifacts") and the graph rows S15-D5 left (page *Evidence graphs*). Change the rows in place; do not keep a before frame.

---

## 1. Objective

Every metadata board now flags an empty field its Source type's citation needs (S15-D20): a solid red dot when nothing answers it, a yellow ring when another field of its chain would also answer it. But a board is only seen when its sheet is open. On a Source page with twelve Artifacts, a researcher cannot tell which of them would print a citation with a hole without opening each one.

After this board, an Artifact row whose own board flags at least one field carries **one mark** in its text column. The mark names the flagged fields, in the board's order, and opens the Artifact sheet scrolled to Copy details. An Evidence graph row does the same and opens the graph form at its metadata. A row whose board flags nothing carries no mark.

**What changes.**

- **The mark.** One control at the foot of a row's text column: "Missing for citation: Jurisdiction".
- **It opens the sheet there.** As the column's "+n more" does today.
- **Filling clears it.** Saving the field in the sheet, or on the Source when the Source's value answers it, removes the mark from every row it answers at once.

**What stays.** Each row's thumbnail, label, ref, Cover badge, description, graph line, actions and right-click menu; the copy-details column's width (320pt at Regular, 440pt at Wide), its first four saved values and "+n more"; the graph row's card, counts and buttons; both sections' headers, order and empty states; the sheets themselves.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| Flagged | A field the citation needs, empty on this owner, and not answered by the Source's value or another field of its chain. The board draws it as the solid dot (Required) or the ring (Possibly required). The engine decides it; the list shows what the board shows |
| Every board below the Source | Most fields are read from the nearest level that holds a value. A census Source with no Jurisdiction flags Jurisdiction on the Source's own board and on every Artifact and graph board under it (user, 2026-11-28), so **every** Artifact row and graph row of that Source carries the mark (user, 2026-11-29). Filling Jurisdiction on the Source clears them all; filling it on one Artifact clears that row only |
| Covered, Optional | A needed field another field or the Source's value already answers, and a field the citation only uses: no mark on the list |
| Which types | On the seed, an Artifact needs what its Source needs (census, certificates, record books: Jurisdiction; Book: Author; Newspaper item: Published in; Voters list: Jurisdiction, Election and Repository), plus Court report's Page, which Pages also answers. 7 of the 29 seeded types need nothing |
| Sizes | Up to 3 flagged fields on a seeded type; a researcher's own type can flag more. Field names up to about 30 characters ("Enumeration district"). Up to 60 Artifacts on a page |
| Copy details column | 320pt at Regular, 440pt at Wide: a 96pt field-name column and the value, the first four saved values, then "+n more". With no saved values it draws nothing and keeps its width |

### 2.1 Copy

The board may refine wording; the PR copies what the board shows. *(today)* marks a string that exists and stays.

| Where | Text |
| --- | --- |
| The mark | "Missing for citation: Jurisdiction" |
| The mark, several fields | "Missing for citation: Jurisdiction, Election, and Repository" (the board's order, joined as the language lists names) |
| The mark, spoken (Artifact) | "Missing for citation in ART-7K2QD: Jurisdiction" |
| The mark, spoken (graph) | "Missing for citation in GPH-4M8TX: Jurisdiction" |
| The mark's spoken hint | "Opens its copy details" (Artifact); "Opens its metadata" (graph) |
| More values | "+2 more" *(today)* |

### 2.2 What this board is not

- The board rows' dots, legend and hints (S15-D20, landed with S15-39).
- The Unknown and Supplied control (S15-D22 → S15-41): an unknown value is a value and clears the mark with no change here.
- The Source date's flag in the page header (S15-D23 → S15-42).
- The list-below hint and Move to Source (S15-D35 → S15-66).
- A mark on the Sources list, the Person page's Sources section, or the citation composer.
- Focusing the flagged field when the sheet opens, a filter "show only marked rows", or a count of marked rows in the section header.
- A citation preview (refused in this spike).

---

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-40** | MM-1 – MM-7, MM-W1 on the Source page's Artifact rows and Evidence graph rows | Unknown and Supplied (S15-41); the date's flag (S15-42); the list-below hint (S15-66) |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| MM-1 | **The mark.** An Artifact row whose board flags at least one field shows one mark at the foot of its text column, under the graph line: the kit Button, ghost, small, flush with the text column's leading edge, with the alert-circle icon in the danger colour and the text "Missing for citation: " and the flagged fields' names. One mark per row, however many fields. |
| MM-2 | **Names.** The names are the flagged fields' labels in the board's order, joined as the language lists names ("Jurisdiction, Election, and Repository"). The mark is one line (the kit Button's height): it truncates at the end, with the whole text on hover as the row's graph line does, and the spoken label always holds every name. |
| MM-3 | **It opens the sheet there.** Clicking the mark, or Space or Return on it, opens the Artifact sheet scrolled to Copy details, exactly as the column's "+n more" does. While a sheet is open the mark does nothing, as "+n more". |
| MM-4 | **Filling clears it.** A row whose board flags nothing has no mark. Saving the field in the sheet removes that row's mark when the sheet saves. Saving a field on the Source's own Metadata section that answers the rows below (Jurisdiction on a census Source) removes the mark from every row it answers at once. Clearing the value brings the mark back. |
| MM-5 | **Graph rows.** An Evidence graph row whose board flags a field shows the same mark at the foot of its text column, under its ref, counts and description, and it opens the graph form at its metadata. |
| MM-6 | **The copy-details column is unchanged.** It shows the first four saved values and "+n more", or nothing, as today. The mark never moves the row's thumbnail, copy-details column or actions; a row grows only when its text column is the taller one. |
| MM-7 | **VoiceOver and keyboard.** The mark is a button: "Missing for citation in ART-7K2QD: Jurisdiction", hint "Opens its copy details"; a graph's names its GPH- ref, hint "Opens its metadata". Tab reaches it after the row's text and before "+n more". The icon is not its own element; a graph row's name, ref, counts and description still read as one element. |
| MM-W1 | **Wide.** Nothing moves. The copy-details column is 440pt at Wide as today; the rows and the graph cards keep their Regular arrangement; a resize across 1600pt keeps the scroll. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page, Artifacts section | Rows; the mark at the foot of the text column | The same rows; the copy-details column 440pt (S15-D14) | Nothing |
| Source page, Evidence graphs section | Graph cards; the mark at the foot of the text column | The same cards; the values column 440pt | Nothing |

---

## 5. Suggested frames

Draw from the existing frames. Frames with an a / b pair are drawn at **Regular** (pane 1102 × 900) and **Wide** (pane 2296 × 1440); the others at Regular.

**Data** (invent every record). Source **1880 census, Calder County** of type **Census**, holding Creator "Calder County enumerator" and Provider "Ancestry", and Jurisdiction only where a frame says so. Its Artifacts: **Page 12, image 1** (Line "14", Dwelling "112", Family "118", Item cited "Ada Robins", Accessed "12 March 2025": five values), **Page 12, image 2** (Line "15"), **Page 13** (no values). Its graph **Household of Ada Robins** (Item cited "Ada Robins"). Source **Kansas Reports, vol. 12** of type **Court report**, holding Published in "Kansas Reports". Its Artifacts: **Smith v. Calder** (Pages "112–118"), **Doe v. Ashby** (no values). Source **1884 voters list, Calder County** of type **Voters list**, holding nothing; one Artifact **Ward 3** (no values).

| Frame | Requirement | Draw |
| --- | --- | --- |
| D21-1a / 1b | MM-1, MM-6, MM-W1 | The census Source page with no Jurisdiction: all three Artifact rows marked "Missing for citation: Jurisdiction" under their graph lines. Copy details unchanged: image 1 four values and "+1 more"; image 2 one value; Page 13 none. 1b at Wide |
| D21-2 | MM-4 | The same page after "Calder County" is saved in the Source's Jurisdiction: no mark on any row |
| D21-3 | MM-1, MM-4 | The Kansas Reports page: Smith v. Calder unmarked (Pages answers Page); Doe v. Ashby marked "Missing for citation: Page" |
| D21-4 | MM-2 | The voters list page at Regular: Ward 3 marked "Missing for citation: Jurisdiction, Election, and Repository" at Regular. If it fits the 320pt column, also draw the same row for a researcher's own type that flags "Jurisdiction, Election, Repository, and Enumeration district", truncated with "…" at the column's end |
| D21-5 | MM-3 | Doe v. Ashby's mark clicked: the Artifact sheet open, scrolled to Copy details. Copy the sheet from S15-D20's frame `d20-6` on page *Artifacts* unchanged; only its data differs: Page shows the board's ring dot and "Or fill in Pages" |
| D21-6a / 6b | MM-5, MM-W1 | The census page's Evidence graphs section with no Jurisdiction: the Household of Ada Robins card marked under its ref and description; its values column unchanged. 6b at Wide |
| D21-7 | MM-7 | D21-1a with keyboard focus on image 1's mark (focus ring) |

Frames without a / b are Regular only: nothing moves at Wide (MM-W1). Hover and pressed are the kit Button's own states; draw none. The mark looks the same whether a field is Required or Possibly required on its board (MM-1: one mark per row).

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Copy-details column | Snowflake | Ship | `macos/App/Features/Sources/MetadataDetailsColumn.swift` `MetadataDetailsColumn` | Unchanged: the mark is not in it |
| The mark's view | Snowflake | New | `macos/App/Features/Sources/SourcePageMissingMark.swift` *(new)* `SourcePageMissingMark` | One view both rows place, so they cannot drift: its two call sites are the Artifact row and the graph row. A Source page snowflake, not kit |
| The mark | Component | Ship | `macos/App/DesignSystem/Components/Button/PVButton.swift` `PVButton` | `variant: .ghost, size: .sm, icon: .circleAlert, flushLeading: true, iconTint: PVColor.danger`. An action that opens a sheet is a Button; no local pill, no Badge-as-button, no new kit control |
| "+n more" | Component | Ship | `PVButton` link sm in `MetadataDetailsColumn` | Unchanged; the mark opens the same place |
| Artifact row | Snowflake | Extend | `SourcePageArtifactRow.swift` `SourcePageArtifactRow` | Places the mark as its text column's last child |
| Graph row | Snowflake | Extend | `SourcePageGraphsView.swift` `SourcePageGraphRow` | Places the mark under its text column, outside the column's combined VoiceOver element |
| Artifact sheet, graph form | Snowflake | Ship | `ArtifactSheet.swift`, `SourceGraphFormDialog.swift` | Unchanged; they open at Copy details / metadata today |

**Non-goals.** No new kit primitive. No new row type; one Source page view for the mark. No mark on a saved value and no per-field marks on the list. No status dot (`PVStatusDot`) on the list: the board's dots each mean one field and the board's legend explains them; the list has no legend, so its mark carries words. No count in the section header. No change to the sheets, the boards, or the Source page's own Metadata section.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions (the mark's place, icon, tone, any copy change) on the **Board** line here and in [`README.md`](README.md). S15-40's plan copies MM-1 – MM-7, MM-W1, the copy and the inventory, refreshes its macOS and Strings sections from the board, and moves from `Blocked — on board S15-D21` to `Planned`. When S15-40 lands, this brief moves to the spike's design archive.
