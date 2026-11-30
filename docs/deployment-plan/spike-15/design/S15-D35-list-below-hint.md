# S15-D35 — Metadata board row: the list-below hint

**Kind:** Claude Design board (**enhancement** of the board rows S15-D20, S15-D33 and S15-D22 left: a saved row on an Artifact, graph or Citation board gains one hint under its value. Extend the existing frames; nothing else on the sheets changes)
**Spike:** Provenencia Spike 15, slice 9
**View:** the metadata board's saved row on the Artifact sheet (edit and add), the Evidence graph form (edit and add), and the citation composer's Citation metadata sheet
**Implements later as:** PR **S15-66**
**Board:** agreed 2026-11-30 (user). [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) page *Artifacts* (`d35-1a`, `d35-1b`, `d35-2`, `d35-3`, `d35-4`) and page *Evidence graphs* (`d35-5`); [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc) frame `D35-6`. Board decisions: the mark is the kit's warning icon (13pt, warning colour) after the field name, so the value keeps its width, not a caption under the value; the sentence, reworded, shows once as a legend above the saved rows while any row at rest carries the mark; VoiceOver reads it after each marked row's value and does not read the legend. LB-1 – LB-5, § 2.1 and the inventory are written to them
**Review:** with the plan, in [`../prs/S15-66-list-below-hint.review.md`](../prs/S15-66-list-below-hint.review.md)
**Depends on:** S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)) and [S15-D20](archive/S15-D20-boards-flag-needed-fields.md): the status dots; S15-64 (landed #959) and [S15-D33](archive/S15-D33-inherited-values.md): the "Overrides Source" caption under a saved value; S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)) and [S15-D22](archive/S15-D22-value-mark-control.md): the row's "⋮" menu
**Related:** working rule "The list entry reads the Source; a board flags a list field set below it" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw on the saved rows of the Artifact sheet (page *Artifacts*), the Evidence graph form (page *Evidence graphs*) on the Source Detail board, and the Citation metadata sheet on the Citation Composer board. Change the rows in place; do not keep a before frame.

---

## 1. Objective

A Source's **source list entry** (its bibliography line, what **Copy source-list entry** copies) reads its fields from the **Source only**, because one line stands for the whole Source and its many Artifacts, graphs and Citations. The full and short citations read a field from the nearest level that holds it (Citation, then graph, then Artifact, then Source), so a value typed on an Artifact still reaches every citation of that Artifact. It never reaches the source list entry.

So a field the source list reads, typed on an Artifact, graph or Citation and not on the Source, is almost always filed one level too low. Today nothing says so: the citation looks right and the source list entry is quietly missing the field.

After this board, such a **saved row says so** with a short hint under its value. The researcher fixes it themselves: type the value on the Source (and clear it here, if it belongs there only). The board offers no button that moves it (user, 2026-11-30).

**What changes.** One hint under the value of a saved row on an Artifact, graph or Citation board, when all three hold: the type's source list reads the field, the Source has no value for it, and this row has one.

**What stays.** Everything else on the row: the label and its status dot, the value, the "Overrides …" caption (on a Citation row it can show with the hint, when the graph or Artifact also holds the field; the hint goes under it), the pencil, the trash, the "⋮" menu. The Source page's own Metadata section never shows the hint. The sheets' widths and columns.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| The source list reads the Source | Its fields come from the Source alone. A value below the Source never prints in it |
| Which fields | Any field the type's source list format reads, whether it prints always or only when it has a value. For a Census: Jurisdiction, Creator, Schedule; for a Book: Author for sorting, Author, Edition, Place of publication, Publisher, Repository |
| The Source has no value | A Source value marked unknown counts as a value: no hint |
| This row has a value | Only a saved row (a value of this owner's own, marked or not). An empty or inherited row never shows the hint |
| Every board below the Source | The Artifact sheet, the graph form and the Citation metadata sheet, in edit and add. A Citation and its graph can both hold the field; each row says so |
| In a sheet | The hint follows what the sheet holds: typing a value onto a row shows the hint once the board's re-read answers; it is not saved until the sheet's Save |
| A hint, never a refusal | The value saves as today. The row offers nothing new: no button, no menu item |
| At rest only | A row in inline edit shows its editor, Save and Cancel, as today, without the hint; it comes back when the edit ends |
| Sizes | The sheets' board column is about 400pt wide (the Citation metadata sheet is 600pt). Field names up to about 30 characters in the 132pt label column. The hint wraps under the value and never truncates |

### 2.1 Copy

The board may refine wording; the PR copies what the board shows.

| Where | Text |
| --- | --- |
| The legend, above the saved rows | "This field cannot be read in the source list citation format. It probably belongs at the source level." |
| A marked row, spoken | the same sentence, read after the row's value |

### 2.2 What this board is not

- A **Move to Source** button or menu item (refused, user 2026-11-30: the researcher moves the value).
- The hint on the Source page's Artifact and graph rows (their read-only details), the Artifacts list, or the Source page's Metadata section.
- The hint on an empty or inherited row.
- Refusing such a value.
- The Copy Source sheet's board (a Source board: the hint never applies).

---

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-66** | LB-1 – LB-5, LB-W1 on the Artifact sheet (edit and add), the Evidence graph form (edit and add) and the Citation metadata sheet | A Move to Source action; the hint anywhere but a saved board row below the Source |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| LB-1 | **The mark.** A marked saved row's field name ends in the kit's warning icon at caption size (13pt) in the warning colour, inline after the last word, so it wraps with the name and the value keeps its full column. No caption under the value, no Callout, no Badge |
| LB-2 | **When.** Only on an Artifact, graph or Citation board, only on a saved row, and only when the type's source list reads the field and the Source has no value for it. A row in inline edit draws its editor and no mark |
| LB-3 | **Where.** The same hint on the Artifact sheet in edit and add, the Evidence graph form in edit and add, and the Citation metadata sheet |
| LB-4 | **VoiceOver.** The sentence (§ 2.1) is read after a marked row's value. The icon and the legend are not read |
| LB-5 | **The legend.** While any saved row at rest carries the mark, the sentence shows once above the saved rows: the warning icon, then the sentence in the board's muted caption style. With no row at rest marked (none, or the only one in inline edit), no legend |
| LB-W1 | **Wide.** Nothing moves. The sheets are the same fixed width at both widths, centred over the pane. A typed value and the scroll survive a resize across 1600pt |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Artifact sheet (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Evidence graph form (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Citation metadata sheet | 600pt sheet over the composer | The same sheet, centred over the composer | Nothing |

---

## 5. Suggested frames

Draw from the existing frames. Frames with an a / b pair are drawn at **Regular** (pane 1102 × 900) and **Wide** (pane 2296 × 1440); the others at Regular.

**Data** (invent every record). Source **1880 census, Calder County** of type **Census**: the Source holds no Jurisdiction. Its Artifact **Page 12, image 1** holds Jurisdiction "Kansas. Calder County" and Line "14". Its Evidence graph **Ashby household** holds Schedule "Population". A Citation of that Artifact and graph holds Jurisdiction "Kansas. Calder County" too.

| Frame | Requirement | Draw |
| --- | --- | --- |
| D35-1a / 1b | LB-1, LB-2, LB-3, LB-W1 | Artifact sheet, edit: Jurisdiction saved with the hint under it; Line saved with no hint (the source list does not read it). 1b at Wide |
| D35-2 | LB-1 | The same row with a long value ("Kansas. Calder County. Township of Ashby, enumeration district 41") wrapping on the board, the hint under it |
| D35-3 | LB-2 | The same sheet with Jurisdiction in inline edit: no hint |
| D35-4 | LB-3 | Add an Artifact: Jurisdiction typed and saved onto the draft board, the hint under it |
| D35-5 | LB-3 | Evidence graph form, edit: Schedule saved with the hint |
| D35-6 | LB-3 | Citation metadata sheet: Jurisdiction saved, "Overrides Artifact: Kansas. Calder County" under it, then the hint; Page saved without |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Metadata board | Snowflake | Extend | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardView` | One board on every owner (rule "One metadata board"): the hint is on its saved row, not a per-sheet addition |
| Saved row | Snowflake | Extend | `MetadataBoardView.savedRow` | Its label carries the mark at rest; its value speaks the sentence as a hint |
| Field name | Snowflake | Extend | `MetadataBoardView.swift` `MetadataBoardLabel` | Gains the mark after the name, as it carries the status dot before it |
| Row caption | Snowflake | Extend | `MetadataBoardView.swift` `MetadataBoardCaption` | The legend is this caption with a warning switch: on, it draws the warning icon before its muted text. No new legend view |
| Warning icon | Component | Ship | `macos/App/DesignSystem/Components/Icon/PVIcon.swift` `PVIcon(.warning)` | At caption size (13pt), warning colour, hidden from VoiceOver, placed as `SourceTypeFormatsSection`'s warning line places its icon |
| Sheets | Component | Ship | `PVFormDialog`, `PVFormColumns`; `ArtifactSheet.swift`, `SourceGraphFormDialog.swift`, `CitationMetadataSheet.swift` | Unchanged widths and columns |

**Non-goals.** No new kit component and no new row view. Not a Callout (too heavy for a per-row hint on a board of up to 30 rows) and not a Badge (the hint is a sentence, not a status). No action, button or menu item. No change to the status dots, the legend, the "⋮" menu or reorder. No hint on the Source page.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions (the hint's wording, its icon) on the **Board** line here and in [`README.md`](README.md). S15-66's plan copies LB-1 – LB-4, LB-W1, the copy and the inventory, fills its macOS and Strings sections from the board, and moves from `Blocked — on board S15-D35` to `Planned`. When S15-66 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
