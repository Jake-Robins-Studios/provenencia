# S15-D23 — Source date: No date, Supplied, and the empty-date flag

**Kind:** Claude Design board (**enhancement** of the Source page header and the date dialog S15-D1 left, and of the date field on the Add Source and Copy Source sheets that S16-D15 and S16-D16 left. Extend those frames; the shared date form itself is unchanged)
**Spike:** Provenencia Spike 15, slice 9
**View:** the Source page header's date; the Source date dialog; the Published date field on the Add Source and Copy Source sheets
**Implements later as:** PR **S15-42**
**Board:** not drawn yet
**Review:** with the plan, in [`../prs/S15-42-source-date-marks.review.md`](../prs/S15-42-source-date-marks.review.md)
**Depends on:** S15-43 (landed #900): the date's unknown and supplied columns and the wire; S15-38 (landed #910): the workspace read's `date_requirement`; S15-41 (landed #1045) and [S15-D22](archive/S15-D22-value-mark-control.md): the kit's Menu button and the Unknown and Supplied recipe; S16-73 (landed #1019) and S16-74 (landed #1038): the date field on the Add and Copy sheets, which carry the date's mark (S16-76, landed #1032)
**Related:** working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [`../source-provenance-date.md`](../source-provenance-date.md); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw on the Source Detail board's page *Source page* (the header's meta row and the date dialog, from S15-D1) and page *Dialogs* (sections "Add Source" and "Copy Source"). Change them in place; do not keep a before frame.

---

## 1. Objective

A Source's date is the date its citations print. Some records give none: a letter with no date cites "n.d.". Other times the researcher dates a record from elsewhere (a postmark, a catalogue), and the citation prints that date in square brackets: "[12 March 1880]". The engine stores both facts on the Source date and prints them, but nothing in the app sets them. And a Source whose type's citations need a date shows no sign of it while undated.

After this board:

- **The date's control.** The Source date dialog and the Published date field on the Add and Copy Source sheets offer **No date** (the record gives none) and **Supplied** (the date is not on the record), and Remove mark on a marked date. It is the boards' Unknown and Supplied choice (S15-D22), with "No date" as the date's name for Unknown.
- **The header reads the mark.** An unknown date reads "n.d." in italics; a supplied date reads "[12 March 1880]", as the citation prints it.
- **The header flags an empty date the type needs.** An undated Source whose type's citations need its date shows the boards' red status dot before "Add published date".

**What stays.** The shared date form (Kind, qualifier, Year, Month, Day, More options), Clear date and its caption, the dialog's title, subtitle, width, Save and Cancel, its refused-date Callout and discard confirm; the header's ref, type, Private switch, thumbnail, Copy and Delete; the sheets' other fields and their order; the Sources list's and the Person page's Published column (an unknown date still reads "Undated" there).

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| No date (unknown) | The record gives no date. The Source has no date and the mark. Citations print "n.d.". It answers the type's need: an unknown date is not flagged |
| Supplied | The date is not on the record; the researcher took it from elsewhere. The Source has a date and the mark. Citations print it in square brackets ("[12 March 1880]", in the citation's long date style) |
| Never both | A date is unknown, supplied or neither. The engine settles the pair when it saves: unknown with a date is a plain date; supplied with no date is no mark |
| Undated | No date and no mark: nobody has said. This is what Clear date leaves. A needed undated date is flagged |
| Needed | The type's citation formats print the date outside every optional group, so an empty date leaves a hole. A used date (inside a group) is not flagged in the header. No seeded type's format offers another field in place of the date; a researcher's format can, and then the dot is the boards' amber ring |
| Draft, not live | The dialog and the sheets hold the mark in their draft: a choice changes the form at once and nothing is written until Save (or Create, Copy). Cancel puts everything back; a changed mark makes the form dirty, so the discard confirm asks |
| Header text | The engine sends a marked date's printed text: "n.d." for unknown, "[12 March 1880]" for supplied. An unmarked date reads as today ("abt 12 Mar 1880") |
| Sizes | The dialog is 520pt; the sheets 560pt; the header's date truncates at the tail at 320pt, as today |

### 2.1 Copy

The board may refine wording; the PR copies what the board shows. *(today)* marks a string that exists and stays.

| Where | Text |
| --- | --- |
| The control (button under the form, leading) | "Mark" |
| The control, spoken | "Mark published date" |
| Menu: Unknown | "No date" |
| Menu: Supplied | "Mark supplied" *(today, the boards' item)* |
| Menu: no mark (on a marked date) | "Remove mark" *(today)* |
| Caption, No date chosen | "Marked no date: the record gives none." |
| Caption, Supplied with a date | "Marked supplied: the date is not on the record." |
| Caption, Supplied with no date yet | "Supplied when saved" *(today, the boards' caption)* |
| Header, unknown date | "n.d." (italic, secondary) |
| Header, supplied date | "[12 March 1880]" |
| Header, unknown, spoken | "Published date, unknown: n.d." *(the boards' spoken form)* |
| Header, supplied, spoken | "Published date, supplied: [12 March 1880]" |
| Header flag, hover | "Needed for this type's citations" |
| Header "Add published date" with the flag, spoken | "Add published date, required for citation" *(the boards' spoken form)* |

### 2.2 What this board is not

- The shared date form's layout or fields (S16-D20, unchanged).
- A flag on the Add or Copy sheet's date field: the sheets do not read the type's requirements for the date yet ([`source-page-followups.md`](../../../ideas/source-page-followups.md)).
- The Sources list's and the Person page's Published column: an unknown date reads "Undated" there, as today.
- A citation preview (refused in this spike).
- The metadata boards' control (S15-D22, built).

---

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-42** | DM-1 – DM-9, DM-W1 on the date dialog, the Source page header, and the Add and Copy Source sheets' date field | The sheets' empty-date flag; a mark in the Sources list or the Person page |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| DM-1 | **The control.** Under the shared date form, at the leading end of the row that holds Clear date (Clear date stays trailing), a small ghost Menu button "Mark" opens an action menu below it on its leading edge: **No date**, **Mark supplied**, and on a marked date **Remove mark**. The item for the date's own mark is disabled, drawn as the kit's disabled menu row. The button is reachable by Tab after the form's fields and before Clear date, and opens with Space or Return; the menu takes ↑ ↓ Return Escape. After a choice, focus is on the button again. The same control in the dialog and on both sheets. |
| DM-2 | **No date.** Choosing No date empties the form and shows "Marked no date: the record gives none." under it, where Clear date's caption shows. Clear date is not offered (there is no date to clear). Save saves the Source with no date and the mark. Typing a date afterwards takes No date back: the caption goes, as typing takes Clear date back. |
| DM-3 | **Supplied with a date.** Mark supplied on a form holding a date shows "Marked supplied: the date is not on the record." under the form. Save saves the date with the mark. |
| DM-4 | **Supplied with no date.** Mark supplied on an empty form puts focus in Year and shows "Supplied when saved" under the form. Save stays disabled in the dialog until the form holds a valid date; a sheet that creates the Source with the form still empty saves it undated and unmarked. Clear date or No date drops the waiting mark. |
| DM-5 | **Remove mark.** Removes the mark and its caption. On an unknown date the form stays empty: Save then saves the Source undated (flagged again if needed). A supplied date keeps its date. |
| DM-6 | **The dialog opens on the saved mark.** Opening the dialog on an unknown Source shows the empty form with DM-2's caption; on a supplied Source, the date with DM-3's caption. The Copy sheet opens on the original's mark. The Add sheet opens with none. |
| DM-7 | **The header reads the mark.** An unknown date shows the calendar icon, "n.d." in italic secondary, and the pencil "Edit published date" (not "Add published date"). A supplied date shows the calendar icon, "[12 March 1880]" in the header date's secondary ink, upright, and the pencil. No Badge. VoiceOver reads § 2.1's spoken lines. |
| DM-8 | **The header flags an empty needed date.** An undated, unmarked Source whose type needs its date shows the boards' status dot (red, solid; the amber ring when the format offers another field in its place) immediately before "Add published date", with § 2.1's hover text. It is a plain mark: no click or focus. A date or No date removes it; a type that does not need the date, or uses it inside a group, shows none. The button's spoken name says the mark. |
| DM-9 | **The header follows.** Saving the dialog redraws the header from the saved Source: a mark, a removed mark, the flag gained or lost. Changing the Source's type redraws the flag for the new type. |
| DM-W1 | **Wide.** Nothing moves. The header's meta row keeps its place in the band at Wide, and the dialog and sheets are the same fixed width at both widths, centred over the pane. An open menu, a chosen mark and a typed date survive a resize across 1600pt. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page header | Meta row wraps after the type when it does not fit, as today | The band at the group width, as today | Nothing |
| Source date dialog | 520pt FormDialog | The same dialog, centred over the pane | Nothing |
| Add Source, Copy Source sheets | 560pt sheet | The same sheet, centred over the pane | Nothing |

---

## 5. Suggested frames

Draw from the existing frames. Frames with an a / b pair are drawn at **Regular** (pane 1102 × 900) and **Wide** (pane 2296 × 1440); the others at Regular. A dialog or sheet frame is drawn once at Regular; it is the same at Wide.

**Data** (invent every record). Source **Letter from Ruth Ashby to her sister** of type **Correspondence**, whose citations need the date. Source **History of Calder County** of type **Book**, whose formats use the date inside a group.

| Frame | Requirement | Draw |
| --- | --- | --- |
| D23-1a / 1b | DM-8, DM-W1 | The Correspondence Source page, undated: the red dot before "Add published date". 1b at Wide |
| D23-2 | DM-7 | The same header, the date marked unknown: "n.d." italic and the pencil, no dot |
| D23-3a / 3b | DM-7, DM-W1 | The same header, dated "12 Mar 1880" marked supplied: "[12 March 1880]" and the pencil. 3b at Wide |
| D23-4 | DM-1 | The date dialog on that Source with a date, the Mark menu open: No date, Mark supplied |
| D23-5 | DM-2 | The dialog after No date: the empty form, its caption, no Clear date |
| D23-6 | DM-3, DM-6 | The dialog opened on the supplied Source: the date, its caption, Clear date, the menu open with Mark supplied disabled and Remove mark |
| D23-7 | DM-4 | The dialog on an undated Source after Mark supplied: Year focused, "Supplied when saved", Save disabled |
| D23-8 | DM-1, DM-6 | Add Source sheet: the Published date field, empty, with the Mark button under the form and no Clear date |
| D23-9 | DM-2, DM-6 | Copy Source sheet of an original marked unknown: the field's empty form with the No date caption |
| D23-10 | DM-8 | The Book Source page, undated: no dot |
| D23-11 | DM-8 | The header with the amber ring (a researcher's format offers another field in the date's place) |
| D23-12 | DM-1, DM-3 | Add Source sheet with a date marked supplied: Mark leading and Clear date trailing in one row, the caption under them |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Source date block | Snowflake | Extend | `macos/App/Features/Sources/SourceDateEditor.swift` `SourceDateEditor` | The one date block the dialog and both sheets draw: the control and its caption join it, so all three get them from one change |
| Menu button | Component | Ship | `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift` `PVMenuButton` | The "Mark" button: ghost, small, labelled, menu on its leading edge. Not the boards' icon-only "⋮": the date has one control, room for a word, and no row actions beside it |
| Unknown and Supplied choice | Recipe | Extend | `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` `PVValueMarkMenu` | The same items as the boards, with the Unknown item named "No date" for the date. Not a Segmented control or Select (one rarely set fact beside a form) |
| Mark caption | Component | Ship | `PVCallout(compact: true)` | Under the form, where Clear date's caption already shows; one caption at a time |
| Header date | Snowflake | Extend | `macos/App/Features/Sources/SourcePageIdentityHeader.swift` `sourceDate` | Reads the engine's printed text for a marked date in today's secondary ink; italic for unknown, as the boards' unknown value |
| Status dot | Component | Ship | `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift` `PVStatusDot` | The header's flag: the boards' dot and colours for Required and Possibly required. No legend in the header: the hover text and the spoken name say what it means. Not a Badge (the boards flag with the dot) |
| Date dialog | Component | Extend | `PVFormDialog`, `SourceDateDialog.swift` | Unchanged width, copy and buttons; Clear date shows while the form holds a date, as on the sheets |
| Add and Copy sheets | Snowflake | Extend | `SourceFields.swift` | Unchanged; the date field gains the control through the date block |

**Non-goals.** No new kit component. No Badge for a mark. No legend in the header. No flag on the sheets. No change to the date form's own fields.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions (the control's weight and place, any copy change) on the **Board** line here and in [`README.md`](README.md). S15-42's plan copies DM-1 – DM-9, DM-W1, the copy and the inventory, fills its macOS and Strings sections from the board, and moves from `Blocked — on board S15-D23` to `Planned`. When S15-42 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
