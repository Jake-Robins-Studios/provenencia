# S16-D16 — Copy Source: the shared Source fields, filled from the original

**Kind:** Claude Design board (**enhancement** of the Copy Source dialog as shipped: a FormDialog with Title and Type, a "Copy from the original" group of four ticks (Published date, Description, Metadata, Credibility) and the Artifact checklist. The dialog takes the shared Source fields that Add Source has, filled with the original's values; the Published date and Description ticks go)
**Spike:** Provenencia Spike 16 (odds and ends), batch 8, slice 8a
**View:** the Copy Source dialog, opened by **Copy…** on a Source page or a Sources list row's menu. One change lands in the shared Source fields and so also shows on Add Source (CS-6)
**Implements later as:** PR **S16-74** (Copy Source edits the date, description and Private)
**Board:** agreed 2026-11-29 — [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Dialogs*, section "S16-D16 · Copy Source": frames `cs-0`, `cs-1a`, `cs-1b`, `cs-2` – `cs-9`, drawn by `Source.dc.html` near `S16-D16`. Frame `cs-6` uses Day 32 (the month is a menu). After the board (user, 2026-11-29): no Reads as strip (Batch 9 rule), so Clear date sits alone, trailing, under the form; the discard confirm is the kit's; no "Source copied" toast
**Depends on:** S16-D15 as agreed and shipped in S16-73 (#1019): the shared Source fields in the order Title, Type | Private, Description, Published date; S16-D20 as agreed and shipped in S16-83 (#1027): the condensed date form. Nothing open
**Related:** working rules "(Batch 8) The Add and Copy sheets share one set of Source fields", "(Batch 8) The Copy request carries values, not ticks", "(Batch 8) A copy carries Private", "(Batch 8) Swift carries the marks it reads" and "(Batch 9) One date form, every host" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); scope entry [S16-74](../../deployment-plan.md#s16-74--copy-source-edits-the-date-description-and-private); bar 45 and bar 52's Copy half; board S16-D17 (the Copy sheet's metadata board, S16-75), written after this one; [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

### This brief is an enhancement

Work on the *Source Detail* board, page *Dialogs*: add a section "S16-D16 · Copy Source" beside the "Add Source" section (S16-D15). Start from the Copy Source dialog as it ships today (described in § 1; draw it once as frame 0 from that description, kept only as the starting point) and from the Add Source frames as S16-D15 and S16-D20 left them. Put the shared Source fields into the Copy dialog **exactly as Add Source draws them**: same order, same Private checkbox beside Type, same date form. **Do not redesign the Source fields or the date form.** Keep the dialog's title, subtitle, buttons, the save-error Callout, the "Copy from the original" group for the ticks that stay, its loading and failure states, and the Artifact checklist.

---

## 1. Objective

Today **Copy…** opens a FormDialog, 520 pt wide: the title "Copy Source", the subtitle "Start a new Source from *1880 census, Ward 4, Altona*. Notes and the Evidence graph are not copied.", then **Title** (filled "Copy of 1880 census, Ward 4, Altona", focused) and **Type** (the original's type), a divider, then a micro-caps heading **Copy from the original** over four ticks: **Published date** (its hint is the original's date, "1 Jun 1880"), **Description** ("The original's description, as written"), **Metadata** ("This Source's values and field layout. Artifacts keep their own.") and **Credibility** ("Grade and argument"). A tick for a part the original lacks is disabled with the hint "None on this Source". While the original's parts are read, the ticks' place shows "Reading the original's parts and Artifacts"; a failed read shows a Callout with **Read again**. Under the ticks, once read, the **Artifact checklist** lists the original's Artifacts, each ticked. The buttons are **Cancel** and **Copy**; Copy is disabled until the parts are read and Title and Type are filled. A failed copy shows a danger Callout above the fields. After Copy the dialog closes and the copy's page opens. The copy is always public.

So the researcher can take the original's date and description only as they are, or not at all, and cannot make the copy private.

What changes: **the dialog shows the shared Source fields that Add Source shows, filled from the original**: Title ("Copy of …"), Type (the original's), **Private** ticked when the original is private, **Description** holding the original's text, and **Published date** holding the original's date in the date form. Each can be changed before Copy. The **Published date** and **Description** ticks go; **Metadata** and **Credibility** stay as ticks under "Copy from the original", and the Artifact checklist stays. The fields show the original's values the moment the dialog opens, before the parts and Artifacts are read: the dialog's opener already holds them. The dialog becomes as wide as Add Source (560 pt) and its body scrolls inside the window.

One change lands in the shared fields and so on Add Source too: a **Clear date** button under the date form, shown while the form holds anything, which empties it (CS-6; user, 2026-11-29). On Copy it is how a researcher makes an undated copy of a dated Source.

What stays: the dialog's title, subtitle, buttons and Callouts; Title and Type and their error rule; the Metadata and Credibility ticks with their hints and absent rule; the loading and failure states of the ticks' place; the Artifact checklist; what happens after Copy; Add Source in every other respect.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| The original | The Source being copied. Its date, description and Private are already in the row that opened the dialog, so they fill the fields at once. Its metadata, credibility and Artifacts are read when the dialog opens. |
| The copy | A new Source. It takes the Title, Type, Published date, Description and Private the dialog shows when Copy is pressed, the metadata and credibility when their ticks are on, and the ticked Artifacts. The original is never changed. |
| The shared Source fields | One view on both dialogs: Title (required), Type (required) with **Private** beside it (a kit Checkbox, its help behind an info icon), Description (one line, optional), Published date (the shared date form inline, optional). Drawn by S16-D15 and S16-D20; this board does not change them, except Clear date (CS-6). |
| Published date | One optional structured date per Source. A blank form means the copy is undated. A form that is not blank and does not read as a date disables Copy and says why, as on Add Source. |
| A date's mark | A Source date can be marked unknown or supplied. The copy keeps the original's mark; no control on this board shows or edits it (S15-42 draws that later). |
| Private | A stored switch, off by default; "Private Sources will be kept out of sharing. Nothing else changes yet." From this board the copy's Private starts as the original's (user, 2026-11-26). |
| Dirty | The dialog asks before it closes when anything differs from what it opened with: a field changed, a tick or an Artifact unticked. Opening More options or changing Kind with nothing typed is not a change. |

### 2.1 What this board is not

- The original's metadata as an editable board (S16-D17, S16-75). The Metadata tick stays exactly as today.
- A control that shows or edits a date's unknown or supplied mark (S15-42).
- A redesign of the Source fields, the date form, the ticks or the Artifact checklist.
- The Source page, the Sources list or the Source date dialog.

---

## 3. Implementation gate

| S16-74 ships | Not S16-74 |
| --- | --- |
| CS-1 – CS-8, CS-W1 | The metadata board on the Copy sheet (S16-75); a marks control (S15-42) |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CS-1 | **Fields.** Under the subtitle and any Callout, the dialog shows the shared Source fields exactly as Add Source does: Title, Type with Private beside it, Description, Published date. Annotate them "Source fields (shared with Add Source)". |
| CS-2 | **Filled from the original.** On open: Title "Copy of *original title*", focused; Type the original's; Private ticked when the original is private; Description the original's text; the date form holding the original's date (a single date, a range, or a phrase), with its kind and qualifier. An original with no description or no date shows that field empty, as Add Source does. The fields are filled and editable while the parts below are still being read. |
| CS-3 | **The ticks that stay.** Under the fields, a divider (Divider), then the heading **Copy from the original** over two ticks, **Metadata** and **Credibility**, with today's hints and absent rule, and today's loading and failure states in their place. The Published date and Description ticks are gone. |
| CS-4 | **Artifacts.** The Artifact checklist stays under the ticks, as today. |
| CS-5 | **Width and scroll.** The dialog is 560 pt wide, as Add Source; Title, Type, Description and the date form take the same widths there. The body scrolls inside the window when it is taller (a range with More options open, a long Artifact checklist); the buttons stay in view. |
| CS-6 | **Clear date** (user, 2026-11-29). A ghost small Button "Clear date" with the trash icon, as the Source date dialog has it, under the date form, shown only while the form is not blank (a year, month, day, time or phrase typed; a kind, qualifier or zone alone is blank). It empties the form; the button then hides and focus goes to Year. This is part of the shared fields, so Add Source shows it too once a date is typed: draw one Add Source frame with it (frame 7). |
| CS-7 | **A date that does not parse.** The form's own errors (Day 32) and, where no field is to blame, the can't-be-saved line show as on Add Source; Copy is disabled while the date does not parse. |
| CS-8 | **Copy and dirty.** Copy writes the copy with what the fields show and what is ticked, closes the dialog and opens the copy's page, whose header shows the date and Private as set. Cancel asks before it closes when anything differs from the dialog as it opened (§ 2, Dirty); with nothing changed it closes at once. |
| CS-W1 | **Wide.** The dialog is a modal over the Source page or the Sources list; at Wide it is the same 560 pt dialog, centered. Nothing moves between widths. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Copy Source dialog | A 560 pt FormDialog centered over the page; the fields, the ticks and the Artifact checklist in one column; the body scrolls when taller than the window allows | The same dialog, centered | Nothing (CS-W1): a form keeps its measure (rule 2) and has nothing to add at Wide |

---

## 5. Suggested frames

Draw over the Source page at Regular (pane 1102 × 900), the page dimmed behind the dialog; frame 1 also at Wide (pane 2296 × 1440). The original is "1880 census, Ward 4, Altona", type Census, private, dated 1 Jun 1880, described "Enumeration district 12", with two metadata values, a credibility grade and three Artifacts.

| Frame | Requirement | What it shows |
| --- | --- | --- |
| 0 | — | Today's Copy dialog, drawn from § 1 as the starting point only |
| 1a / 1b | CS-1 – CS-5, CS-W1 | On open, read: Title "Copy of 1880 census, Ward 4, Altona" focused, Type Census, Private ticked, Description "Enumeration district 12", the date 1 Jun 1880 with Clear date under it, the two ticks on, three Artifacts ticked. Regular and Wide |
| 2 | CS-2, CS-3 | On open, still reading: the fields filled as in frame 1, the ticks' place showing "Reading the original's parts and Artifacts", Copy disabled |
| 3 | CS-2, CS-3 | An original with no date, no description, no credibility, not private: Description and the date form empty with no Clear date, Private unticked, Credibility disabled with "None on this Source" |
| 4 | CS-2 | An original dated by a range, 1879 to 1880 |
| 5 | CS-2, CS-6, CS-8 | Edited: the year changed to 1881, the description changed, Private unticked; then Clear date pressed: the form empty, the button gone, focus on Year |
| 6 | CS-7 | Day 32 typed (the month is a menu): the form's own error, Copy disabled |
| 7 | CS-6 | Add Source with 1880 typed in the date form: Clear date shown under it |
| 8 | CS-8 | Cancel after frame 5's edits: the kit's discard confirm |
| 9 | CS-5 | More options open on a range, with the Artifact checklist below: the body scrolling inside the window |

Under each frame, note what the board changed from today's dialog.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Copy Source dialog | Snowflake | Extend | `macos/App/Features/Sources/SourceCopyDialog.swift` `SourceCopyForm` | The FormDialog host: the save Callout, the shared Source fields, the divider, the two ticks, the Artifact checklist. Width 560, body scrolls (CS-5) |
| Form dialog | Component | Extend | `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift` | Width, dirty confirm, running state, scrolling body. S16-74 adds `PVFormDialogScroll`: the body returns to its top after a refusal shown there, for every form dialog; no visual change |
| Source fields | Snowflake | Extend | `macos/App/Features/Sources/SourceFields.swift` `SourceFields` | The shared fields, unchanged but for Clear date (CS-6); Copy passes the `sources.copy` prefix |
| Title and Type fields | Snowflake | Ship | inside `SourceFields` (S16-74 folds `SourceTitleTypeFields.swift` into it) | Look and behave as today; unchanged on the board |
| Date block | Snowflake | Extend | `macos/App/Features/Sources/SourceDateEditor.swift` (the form: `macos/App/Features/Dates/DateValueEditorForm.swift`) | The condensed form as S16-D20 drew it, filled from the original (CS-2), not redrawn; the block gains Clear date under the form |
| Clear date | Component | Ship | `PVButton`, drawn by the date block (`macos/App/Features/Sources/SourceDateEditor.swift`) | Ghost, small, trash icon, "Clear date": the Source date dialog's own button, moved into the shared date block so every host draws the same one; a Button, not an IconButton or an ink link (CS-6). The Source date dialog looks the same |
| Private checkbox and its help | Component | Ship | `PVCheckbox`, `PVHelpIcon` | As Add Source draws them, beside Type |
| Part tick | Component | Ship | `macos/App/DesignSystem/Components/CopyPartTick/PVCopyPartTick.swift` | Metadata and Credibility only (CS-3) |
| Loading and failure of the parts | Component | Ship | `PVFormLoadArea` | Unchanged, around the two ticks |
| Artifact checklist | Recipe | Ship | `macos/App/DesignSystem/Recipes/ArtifactChecklist/PVArtifactChecklist.swift` | Unchanged (CS-4) |
| Copy | — | Extend | `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings` | Removed: the Published date and Description tick labels and the Description tick's hint. Reused: every Source field's copy, "Clear date" from the Source date dialog. Nothing new |

**Non-goals.** No new kit primitive beyond `PVFormDialogScroll` (a value the form dialog takes, drawing nothing), no new string, no second set of Source fields for Copy, no tick for the date or description, no mark control, no Callout for clearing the date (the Source date dialog's "Save will clear" caption belongs to a dialog that saves an existing date; here an empty form is simply undated).

---

## 7. Handoff

When the board is agreed, write its choices into the requirements it changed and the **Board** line, with the frame names. The S16-74 plan ([`../prs/S16-74-copy-source-fields.md`](../../prs/S16-74-copy-source-fields.md), [`plan-pr`](../../../../../.agents/skills/plan-pr/SKILL.md)) copies CS-1 – CS-8 and CS-W1 into its Scope and this inventory into its design, and moves from `Blocked — on board S16-D16` to `Planned`. When S16-74 lands, the brief moves to the spike's design archive. S16-D17 extends these frames with the metadata board.
