# S15-D40 — Metadata board: a field's ⓘ

**Kind:** Claude Design board (**enhancement** of the board rows S15-D20, S15-D22, S15-D33 and S15-D35 left: a described field's name gains an ⓘ, and the Add field row gains one once a field is picked. Extend the existing frames; nothing else on the pages and sheets changes)
**Spike:** Provenencia Spike 15, slice 10
**View:** the metadata board on the Source page's Metadata section, the Artifact sheet (edit and add), the Evidence graph form (edit and add), the Copy Source sheet and the citation composer's Citation metadata sheet: its saved, suggested and inherited rows and its Add field row
**Implements later as:** PR **S15-73**
**Board:** — (not drawn yet)
**Review:** with the plan, in [`../prs/S15-73-board-field-help-and-return.review.md`](../prs/S15-73-board-field-help-and-return.review.md)
**Depends on:** S15-39 (landed #1035) and [S15-D20](archive/S15-D20-boards-flag-needed-fields.md): the status dots in the label's leading inset; S15-66 (landed #1062) and [S15-D35](archive/S15-D35-list-below-hint.md): the warning icon after a saved row's name; S15-41 (landed #1045) and [S15-D22](archive/S15-D22-value-mark-control.md): the row's "⋮" menu
**Related:** working rules "Board tooltips open from the keyboard", "A field's description is behind an ⓘ" and "The Add field row explains its picked field" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw on the Source page's Metadata section (page *Source page*), the Artifact sheet (page *Artifacts*) and the Evidence graph form (page *Evidence graphs*) on the Source Detail board, and the Citation metadata sheet on the Citation Composer board. Change the rows in place; do not keep a before frame.

---

## 1. Objective

Every metadata field carries a **description**: one sentence that says what the field holds and how to write it ("The county, province, state or country whose office registered, keeps or enacted the record, smallest first, as it should appear in a citation (Calder County, Westmark)."). The 72 seeded fields all have one; a researcher's own field may have one or none. Today no board shows it: a researcher who does not know what Jurisdiction or Schedule means has to open the Metadata settings page.

After this board, a **described field explains itself behind an ⓘ** beside its name, on every board row. Hovering it shows the description as a tooltip; Tab reaches it and Space or a click opens the description in a small card; VoiceOver reads it. The description is **never drawn as text on the page** (user, 2026-12-01): it shows only when the researcher hovers, clicks or activates the ⓘ.

The **Add field** row does the same for the field it has picked: once a field is picked, an ⓘ beside the picker explains it. The picker's list is unchanged: each row is the field's label and key, with no description.

**What changes.** An ⓘ after a described field's name on saved, suggested and inherited rows; an ⓘ beside the Add field row's picker once a described field is picked.

**What stays.** Everything else on the rows: the status dot before a suggested name, the list-below warning icon after a saved name, the value, the captions, the pencil, the trash, the "⋮" menu, the reorder handle. The 132pt label column. The picker's list and its width. The Metadata section header's own help icon. The sheets' widths and columns.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| A description | One sentence, 50 to 170 characters for the seeded fields; a researcher's own field may have none. The researcher edits it on the Metadata settings page, not here |
| No description | No ⓘ, and nothing in its place: the name sits as today |
| Every row kind | A saved row (bold name, reorder handle), a suggested row (muted name in a dashed card, a status dot before it), and an inherited row (the same dashed card, the inherited value read only) all get the ⓘ |
| Field names | Up to about 30 characters ("Election or register", "Author for sorting", "Place of publication") in the 132pt label column; a long name wraps to two lines |
| The ⓘ is a control | The kit's **HelpIcon** (`PVHelpIcon`, glyph `info.circle`), the same control as the Metadata header's ⓘ but with the info glyph: a 15pt muted icon with a 4pt ring margin (23pt square). Tab stops on it; Space or a click opens a 260pt card under it; Escape or a click outside closes it; hover shows the same text as the system tooltip |
| A row's name and its marks | A saved row may already end its name with the list-below warning icon (13pt, warning colour); a suggested row has a status dot in the leading inset before the name. The ⓘ joins these; the board decides where it sits against them |
| The Add field row | A card at the board's foot: the field picker (150pt on the Source page, 168pt in a sheet), the value input, ✓ and ✕; under it, a refusal or the "taken" notice. Before a pick, no ⓘ |
| Up to 30 suggestions | A census Source can show about 30 rows; each described row has an ⓘ, so the column holds many. They must read as quiet help, not as noise |
| VoiceOver | The ⓘ speaks "About <field>", then the description as its hint. The inputs that take typing (a suggestion's value, an inline edit, the Add field row's value) also carry the description as their hint, so a VoiceOver user hears it where they type |

### 2.1 Copy

The board may refine wording; the PR copies what the board shows.

| Where | Text |
| --- | --- |
| The ⓘ, spoken | "About <field>" ("About Jurisdiction") |
| The ⓘ's card and tooltip | the field's description, as the researcher wrote it |

### 2.2 What this board is not

- A description drawn as text anywhere on the page: under a name, under a value, in the picker's rows (user, 2026-12-01).
- A wider picker list, or any change to the picker's rows.
- An ⓘ on the Source page's Artifact and graph rows (their read-only details), the Artifacts list or the Source type page's suggestion picker.
- Return saving or moving between rows: S15-73 ships it too, but it draws nothing.
- Editing a description.

---

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-73** | FH-1 – FH-6, FH-W1 on every metadata board: the Source page, the Artifact sheet (edit and add), the Evidence graph form (edit and add), the Copy Source sheet and the Citation metadata sheet | A description drawn on the page; a change to the picker's list |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| FH-1 | **The ⓘ.** A field with a description shows the kit's HelpIcon (info glyph, muted, 15pt) beside its name on a saved, a suggested and an inherited row, inside the 132pt label column. The board draws where it sits against the name, the status dot and the list-below warning icon, and how a two-line name wraps around it. The value column keeps its width |
| FH-2 | **No description, no ⓘ.** A field with an empty description shows its name as today, with nothing in the ⓘ's place |
| FH-3 | **Open.** Hover shows the description as the system tooltip. Tab reaches the ⓘ, with the kit's focus ring; Space or a click opens the description in the kit's 260pt card under it, Escape or a click outside closes it. Draw the card open on a row near the column's foot as well as one at the top |
| FH-4 | **The Add field row.** Once a field with a description is picked, an ⓘ for it sits beside the picker; the value input keeps its width or gives up only what the ⓘ needs. Before a pick, and for a field with no description, no ⓘ. The picker's list rows are unchanged: label and key. The board picks which way the ⓘ's 260pt card opens here (its leading or trailing edge lined up with the ⓘ) so it stays inside the 168pt-picker sheet |
| FH-5 | **Quiet.** On a board of 30 rows the ⓘs read as help, not as a second column of marks: muted, never coloured, no badge |
| FH-6 | **In edit.** A row in inline edit keeps its ⓘ beside the name; the editor and its Save and Cancel are as today |
| FH-W1 | **Wide.** Nothing moves. The Source page's Metadata section keeps its column at both widths; the sheets keep their fixed width, centred over the pane. A row's open card and a typed value survive a resize across 1600pt |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page, Metadata section | The section in the page's band, as today | The same section in the page's side column, as today | Nothing new: the ⓘ sits in the label column at both widths |
| Artifact sheet (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Evidence graph form (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Citation metadata sheet | 600pt sheet over the composer | The same sheet, centred over the composer | Nothing |

---

## 5. Suggested frames

Draw from the existing frames. Frames with an a / b pair are drawn at **Regular** (pane 1102 × 900) and **Wide** (pane 2296 × 1440); the others at Regular.

**Data** (invent every record). Source **1880 census, Calder County** of type **Census**. Saved: Jurisdiction "Kansas. Calder County", Repository "Westmark State Archives", and a researcher's field **Box label** with no description, value "Blue box 3". Suggested: Schedule, Enumeration district, Line, Page. Its Artifact **Page 12, image 1** holds Line "14", inherits Repository from the Source, and its Provider "Ancestors" carries the list-below mark (the Source has none). Descriptions: Jurisdiction's as quoted in § 1; Schedule "Which schedule of the census the record is on, as it should appear in a citation (Population)."; Provider "Who provides the copy, as it should appear in a citation (Westmark Heritage)."; Box label none.

| Frame | Requirement | Draw |
| --- | --- | --- |
| D40-1a / 1b | FH-1, FH-2, FH-5, FH-W1 | Source page, Metadata section: saved Jurisdiction and Repository with the ⓘ, Box label without; the suggestions under "Suggested by this type", each with its dot and ⓘ. 1b at Wide |
| D40-2 | FH-3 | The same section, Jurisdiction's ⓘ focused, its card open; and a lower suggestion's ⓘ hovered with the tooltip |
| D40-3 | FH-1 | Artifact sheet, edit: Provider saved with the list-below warning icon and the ⓘ; Repository inherited with the ⓘ; a long-named suggestion ("Election or register") wrapping with its ⓘ |
| D40-4 | FH-6 | The same sheet, Provider in inline edit: the ⓘ stays beside the name |
| D40-5 | FH-4 | Source page, Add field row: before a pick (no ⓘ); Schedule picked (its ⓘ beside the picker, a value typed); Box label picked (no ⓘ) |
| D40-6 | FH-4 | Artifact sheet in add mode: the Add field row with Provider picked and its ⓘ, at the sheet's 168pt picker width |
| D40-7 | FH-1 | Citation metadata sheet: Page saved and Jurisdiction inherited, both with the ⓘ |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Help icon | Component | Ship | `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift` `PVHelpIcon(icon: .info, …)` | The one ⓘ (rule "Board tooltips open from the keyboard"): Tab, Space, click, hover, Escape and VoiceOver are its own. No new icon control, no local tooltip |
| Field name | Snowflake | Extend | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardLabel` | Draws the ⓘ for a described field, beside the name, with the dot and the warning icon it already draws. Every row kind draws its name through it, so every row gets the ⓘ from one place |
| Saved, suggested and inherited rows | Snowflake | Ship | `MetadataBoardView.savedRow`, `MetadataBoardSuggestionRow`, `MetadataBoardInheritedRow` | Unchanged but for the label |
| Add field row | Snowflake | Extend | `MetadataBoardView.swift` `MetadataBoardAddRowView` | Gains the picked field's ⓘ beside its `PVComboBox` |
| Field picker | Component | Ship | `macos/App/DesignSystem/Components/ComboBox/PVComboBox.swift` `PVComboBox`, `PVComboBoxPlainRow` | Unchanged: its width, its rows (label and key) and its filter |
| Metadata header ⓘ | Component | Ship | `macos/App/Features/Sources/SourcePageMetadataView.swift` `PVHelpIcon(icon: .circleHelp, …)` | Already the kit's HelpIcon; unchanged |
| Status dot, warning icon | Component | Ship | `PVStatusDot`, `PVIcon(.warning)` in `MetadataBoardLabel` | Unchanged |

**Non-goals.** No new kit component and no change to `PVHelpIcon` or `PVComboBox`. No description text on the page. Not a Callout, Badge or caption: the description is behind the ⓘ. No popover of its own: the card is the HelpIcon's.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions (where the ⓘ sits against the name and the marks; how a wrapped name takes it; where the Add field row puts it) on the **Board** line here and in [`README.md`](README.md). S15-73's plan copies FH-1 – FH-6, FH-W1 and the inventory, fills its macOS section from the board, and moves from `Blocked — on board S15-D40` to `Planned`. When S15-73 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
