# S15-D22 — Metadata board row: the Unknown and Supplied control

**Kind:** Claude Design board (**enhancement** of the board rows S15-D20 left: every row gains one control that marks its value unknown or supplied, and a marked row says so. Extend the existing frames; the sheets' and the page's other parts are unchanged)
**Spike:** Provenencia Spike 15, slice 9
**View:** the metadata board row on every board: the Source page's Metadata section, the Artifact sheet (edit and add), the Evidence graph form (edit and add), and the citation composer's Citation metadata sheet; and the read-only metadata details on the Source page's Artifact rows and Evidence graph rows, which draw a marked value the way the board does
**Implements later as:** PR **S15-41**
**Board:** agreed 2026-11-30 (user). The kit gains `PVMenuButton` and the recipe `PVValueMarkMenu` in the [design system](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe) (their READMEs and `.d.ts`); [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) page *Source page*, section "S15-D22 · Unknown and supplied" (`d22-1a`, `d22-1b`, `d22-2` – `d22-8`), page *Artifacts* (`d22-9a`, `d22-9b`, `d22-10`, `d22-11`, `d22-12`, `d22-16a`, `d22-16b`), page *Evidence graphs* (`d22-13a`, `d22-13b`, `d22-14`); [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc) frame `D22-15`. Board decisions: the control is one icon-only "⋮" row menu (`ellipsis-vertical`, spoken "More for Place of publication"), the last control on every row at rest, after the pencil and trash, its menu lined up with the button's trailing edge; its items are Mark unknown, Mark supplied, Remove mark on a marked value, and Dismiss suggestion where the row can be dismissed, which replaces the row's ✕; Mark supplied is disabled while a Supplied waits; the Unknown confirm's button has no trash icon. VM-1, § 2.1 and the inventory below are written to them
**Review:** with the plan, in [`../prs/S15-41-metadata-row-marks.review.md`](../../prs/S15-41-metadata-row-marks.review.md)
**Depends on:** S15-37 (landed #879): the two facts on every metadata value and each field's unknown text; S16-76 (landed #1032): every board carries and sends each row's mark, and every write settles it; S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)) and [S15-D20](archive/S15-D20-boards-flag-needed-fields.md): the status dots and legend; S15-56 (landed #982) and [S15-D29](archive/S15-D29-citation-composer-metadata.md): the Citation metadata sheet and its Page row; [S15-D33](archive/S15-D33-inherited-values.md): the inherited row
**Related:** working rules "A value can be marked unknown or supplied", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [`evidence-explained-citation-map.md` § 6.10](../../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw on the board rows S15-D20 left on the Source Detail board (the Source page's Metadata section, page *Artifacts* sections "Artifact sheet" and "Add artifact", page *Evidence graphs* section "Evidence graph form") and on the Citation metadata sheet of the Citation Composer board. Change the rows in place; do not keep a before frame.

---

## 1. Objective

A citation sometimes needs a fact the record does not give: a book with no place of publication cites "n.p.", a page with no number cites "unpaginated". Other times the researcher knows a fact from elsewhere and the citation prints it in square brackets: "[Topeka]". The engine stores both facts on every metadata value and prints them, but no board lets a researcher set them, so a needed field the record does not give stays flagged forever.

After this board, **every board row has one control** that marks its value **Unknown** or **Supplied**, or neither. A marked row reads as the citation prints it: an unknown row "n.p." and no longer flagged, a supplied row "[Topeka]".

**What changes.**

- **The control.** One small control on every row at rest: saved, empty (suggested) and inherited. It offers Unknown and Supplied on every row, and Remove mark on a marked one (user, 2026-11-29).
- **Unknown.** Marking a row unknown saves it with no text. On a row that holds text, the text goes; on the Source page that asks first.
- **Supplied.** Marking a row with text supplied saves the mark. On a row with no text yet, the mark waits for the row's text and is saved with it.
- **A marked row reads as the citation prints it.** An unknown row reads its field's unknown text ("n.p."), or "Unknown" when the field has none. A supplied row reads its text in square brackets ("[Topeka]"), as an inherited supplied value already does. No Badge: one reading per mark, on every board.
- **The Source page's Artifact and graph rows read it too.** Their read-only details (the first four values beside each row) draw a marked value the same way, where today an unknown value would draw nothing.

**What stays.** Which rows a board holds and their order, the Artifact and graph rows' layout and their "+n more", the status dots and the legend (S15-D20), the saved rows' reorder handle, inline edit and trash, the empty row's input and Save, the inherited row ("From Source", its override pencil), the Add field row, the sheets' widths and columns, the Source page's sections.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| Unknown | The record does not give the value. It has no text. The citation prints the field's unknown text: "n.p." for Place of publication and Publisher, "unpaginated" for Page; a field with no unknown text prints nothing in that place, and the board reads "Unknown". Unknown answers the field: an unknown row is a saved row and carries no status dot |
| Supplied | The value is not on the record: the researcher took it from elsewhere. It has text, and the citation prints it in square brackets ("[Topeka]") |
| Never both | A value is unknown, supplied or neither. The engine settles the pair against the text when it saves: unknown with text is a plain value; supplied with no text is no mark |
| Every row | Every board row can be marked: a saved value, an empty suggested row, and an inherited row (marking it gives this owner its own value, overriding the Source's, as typing does today) |
| At rest only | A row in inline edit shows its Save and Cancel, as today, and no control. The control comes back when the edit ends |
| Unknown over text | Marking a row that holds text unknown removes the text. On the Source page, which writes at once, a confirm asks first, as the trash does. In a sheet, which saves with its owner's Save, it happens at once: the sheet's Cancel puts it back |
| Supplied with no text | Supplied needs text. Chosen on a row with no text (empty, inherited, or unknown), the mark waits: the empty row's input takes focus, an inherited or unknown row opens its inline edit, and "Supplied when saved" shows under it. The row's Save saves the text with the mark. Cancel or Escape drops it, and so does Unknown chosen on a waiting empty row |
| Remove mark | On an unknown row, removing the mark removes the value: the row is empty again (or leaves the board, as a cleared value does). Nothing typed is lost, so it does not ask. On a supplied row, removing the mark keeps the text |
| Editing an unknown row | Typing text into an unknown row and saving it makes a plain value: the engine drops Unknown. In a sheet, the row reads the same once the sheet's next engine read answers |
| Inherited value | An inherited value marked at the Source already reads as printed ("n.p." italic, "[Topeka]"), with "From Source"; this board does not change it |
| Sizes | A board of up to 30 rows, every one with the control. Field names up to about 30 characters in the 132pt label column. The sheets' board column is about 400pt wide; the Citation metadata sheet is 600pt; the Source page's Artifact and graph details are a 320pt column (440pt at Wide) with a 96pt label |
| Width budget | In the 400pt board column a row holds the reorder handle, the 132pt label, the value, the control, and the pencil or trash or ✕. The control may be icon-only there (its spoken label stays "Mark Place of publication"); the label column never shrinks; the value wraps on the board. In the details column the value truncates at the tail on one line, as today, with the whole value on hover |

### 2.1 Copy

The board may refine wording; the PR copies what the board shows. *(today)* marks a string that exists and stays.

| Where | Text |
| --- | --- |
| The control (its button) | "⋮", icon-only |
| The control, spoken | "More for Place of publication" |
| Menu: Unknown | "Mark unknown" |
| Menu: Supplied | "Mark supplied" |
| Menu: no mark (on a marked row) | "Remove mark" |
| Menu: dismiss (a row that can be dismissed) | "Dismiss suggestion" |
| Unknown row, field with unknown text | "n.p." (the field's unknown text, italic) |
| Unknown row, field with none | "Unknown" *(today, on an inherited unknown value)* |
| Unknown row, spoken | "Place of publication, unknown: n.p." |
| Supplied row | "[Topeka]" |
| Supplied row, spoken | "Place of publication, supplied: [Topeka]" |
| A Supplied mark waiting for text | "Supplied when saved" (under the input, in the board's caption style) |
| Confirm title (Source page, row with text) | "Mark Place of publication unknown?" |
| Confirm message | "Its value “Wichita” is removed." |
| Confirm buttons | "Mark unknown" · "Keep value" *(today, the trash confirm's Keep value)* |

### 2.2 What this board is not

- The Source date's No date and Supplied in the date dialog and header (S15-D23 → S15-42).
- Editing a field's unknown text on the Metadata page (S15-D25 → S15-46).
- The ⓘ beside a described field's name (S15-D40 → S15-73); the list-below hint and Move to Source (S15-D35 → S15-66).
- The Copy Source sheet's board (Spike 16, S16-75).
- A mark on the Add field row: a value added there is a saved row, which has the control.
- The control on a row in inline edit.
- A citation preview (refused in this spike).

---

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-41** | VM-1 – VM-10, VM-W1 on the Source page, the Artifact sheet (edit and add), the graph form (edit and add), the Citation metadata sheet, and the Source page's Artifact and graph rows | The date's control (S15-42); the unknown text's editor (S15-46); the ⓘ (S15-73); the list-below hint (S15-66) |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| VM-1 | **The control.** Every board row at rest ends in one icon-only "⋮" row menu (spoken "More for Place of publication"), after the pencil and trash, replacing the ✕, opening an action menu below it on its trailing edge: **Mark unknown**, **Mark supplied**, on a marked row **Remove mark**, and **Dismiss suggestion** where the row can be dismissed. The item for the row's own mark is disabled, drawn as the kit's disabled menu row. The button is reachable by Tab and opens with Space or Return; the menu takes ↑ ↓ Return Escape as every action menu does. After a choice, focus is on that row's button again, also when the row moved from the suggestions to the saved list. A row in inline edit has no control. |
| VM-2 | **Unknown on a row with no text.** On an empty suggested row (with or without typed text) or an inherited row, Unknown saves at once on the Source page, into the draft in a sheet. The row becomes a saved row reading VM-4; its status dot goes. Text typed and not saved in the row is dropped, as Escape drops it. |
| VM-3 | **Unknown on a row with text.** On the Source page, Unknown on a saved row with text opens the confirm (§ 2.1); Mark unknown saves it with no text, Keep value changes nothing. In a sheet, it happens at once with no confirm. |
| VM-4 | **An unknown row reads.** The value place shows the field's unknown text in italic secondary ("n.p."), or "Unknown" in italic when the field has none, where the text would be. It keeps the reorder handle, the inline edit (opening empty) and the trash. No Badge. |
| VM-5 | **A supplied row reads.** Supplied on a row with text saves the mark at once on the Source page, into the draft in a sheet. The row reads its text in square brackets, "[Topeka]", in the value's normal style, as an inherited supplied value does. No Badge. |
| VM-6 | **Supplied on a row with no text.** On an empty row, Supplied focuses its input and shows "Supplied when saved" under it. On an inherited or unknown row, it opens the row's inline edit, empty, with the caption under the text area. The row's Save saves the text with the mark. Cancel, Escape, or (on the empty row) Unknown chosen meanwhile drops the waiting mark. |
| VM-7 | **Remove mark.** On a supplied row it keeps the text and drops the mark. On an unknown row it removes the value with no confirm: the row is empty again, with its status dot back (or it leaves the board, as a cleared value does). |
| VM-8 | **Where.** The same control and the same marked rows on the Source page's Metadata section, the Artifact sheet in edit and add, the Evidence graph form in edit and add, and the Citation metadata sheet, whose Page row marked unknown reads "unpaginated". The Add sheet and Add form draw the rows as their edit frames do. |
| VM-9 | **VoiceOver.** The button reads "More for Place of publication". An unknown row's value reads "Place of publication, unknown: n.p."; a supplied one "Place of publication, supplied: [Topeka]". A choice that saves is announced by the row's new value, as a save is today. |
| VM-10 | **The Source page's rows.** An Artifact row's and an Evidence graph row's read-only details draw an unknown value as VM-4 does and a supplied value as VM-5 does, at the details' caption size, on one line, the value truncating first. They have no control: the row's sheet or form has it. VoiceOver reads them as VM-9. |
| VM-W1 | **Wide.** Nothing moves. The Source page's Metadata section keeps its place and width at Wide, the details column takes its 440pt Wide width as today, and the sheets are the same fixed width at both widths, centred over the pane. An open menu, a waiting Supplied mark, a typed value and the scroll survive a resize across 1600pt. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page, Metadata section | As today | As today (its Page columns place) | Nothing |
| Source page, Artifact and graph rows' details | 320pt column, as today | 440pt column, as today | Nothing |
| Artifact sheet (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Evidence graph form (edit, add) | 880pt sheet, two columns; the board in the right column | The same sheet, centred over the pane | Nothing |
| Citation metadata sheet | 600pt sheet over the composer | The same sheet, centred over the composer | Nothing |

---

## 5. Suggested frames

Draw from the existing frames. Frames with an a / b pair are drawn at **Regular** (pane 1102 × 900) and **Wide** (pane 2296 × 1440); the others at Regular. Each fixed-width sheet gets one Wide frame (it is the same sheet, centred); the other sheet frames are drawn at Regular only. The Add sheet and Add form are drawn once each; their rows are the edit frames' rows.

**Data** (invent every record). Source **History of Calder County** of type **Book**: Author "Ashby, Ruth" and Author for sorting saved; Place of publication and Publisher needed (their unknown text is "n.p."); Edition, Format, Provider, URL and Accessed used. Source **1880 census, Calder County** of type **Census**, as S15-D20's frames: Jurisdiction needed, holding "Calder County" where a frame says so. Its Artifact **Page 12, image 1**, Line "14". Source **Kansas Reports, vol. 12** of type **Court report**, its Citations needing Page (unknown text "unpaginated").

| Frame | Requirement | Draw |
| --- | --- | --- |
| D22-1a / 1b | VM-1, VM-4, VM-W1 | The Book Source page with Place of publication marked unknown ("n.p." italic, no dot) and Publisher empty and flagged; every row's "⋮". 1b at Wide |
| D22-2 | VM-1 | D22-1a with the menu open on the empty Publisher row: Unknown, Supplied |
| D22-3 | VM-5 | Place of publication "Topeka" marked supplied: "[Topeka]" |
| D22-4 | VM-1, VM-7 | The menu open on the supplied row: Unknown, Supplied (disabled), Remove mark |
| D22-5 | VM-3 | The confirm over the Source page: Place of publication holds "Wichita", Unknown chosen |
| D22-6 | VM-6 | Supplied chosen on the empty Publisher row: its input focused, "Supplied when saved" under it |
| D22-7 | VM-6 | Supplied chosen on the unknown Place of publication row: its inline edit open, empty, the caption under the text area, Save and Cancel, no control |
| D22-8 | VM-1 | A row whose field name wraps ("Enumeration district"), saved and marked supplied: the button aligned to the first line |
| D22-9a / 9b | VM-2, VM-8, VM-W1 | Artifact sheet, edit, census: Jurisdiction inherited ("Calder County", "From Source"); Line saved; URL marked unknown ("Unknown" italic); the controls icon-only if the column needs it. 9b at Wide |
| D22-10 | VM-2, VM-8 | The same sheet after Unknown on the inherited Jurisdiction: a saved row, "Unknown" italic, "Overrides Source: Calder County" |
| D22-11 | VM-6 | The same sheet, Supplied chosen on the inherited Jurisdiction: its override edit open with "Supplied when saved" |
| D22-12 | VM-8 | Add an Artifact: the draft board as D22-9a, before anything is typed |
| D22-13a / 13b | VM-8, VM-W1 | Evidence graph form, edit: one row marked supplied, one unknown. 13b at Wide |
| D22-14 | VM-8 | Add an Evidence graph: the draft board as D22-13a |
| D22-15 | VM-2, VM-8 | Citation metadata sheet of a Kansas Reports Citation: Page marked unknown, reading "unpaginated", no dot |
| D22-16a / 16b | VM-10, VM-W1 | The census Source page's Artifacts: Page 12, image 1's details with Line "14", URL unknown ("Unknown" italic) and Provider "[Ancestry]". 16b at Wide |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Metadata board | Snowflake | Extend | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardView` | One board on every owner (rule "One metadata board"): the control is on its rows, not a second board or a per-host row |
| Menu button | Component | New | `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift` *(new)* | A Button that opens the kit's action menu (ContextMenu's action menu) below itself. Second call site: the citation composer's Clear menu (`CitationComposerViewerPane.clearMenuButton`), which today hand-writes the same trigger |
| Unknown and Supplied control | Recipe | New | `macos/App/DesignSystem/Recipes/ValueMark/PVValueMarkMenu.swift` *(new)* | The mark items (Mark unknown, Mark supplied, Remove mark), which the board's "⋮" row menu (a board-private Menu button) shows beside Dismiss suggestion. Second call site: S15-42's date dialog. Not a Segmented control (← → would write a mark per keypress on the Source page, and three segments on 30 rows are louder than the row) nor a Select (a value field on every row, where the mark is rarely set) |
| Saved row | Snowflake | Extend | `MetadataBoardView.savedRow` | Gains the control at rest and VM-4 / VM-5's reading |
| Empty suggestion row | Snowflake | Extend | `MetadataBoardView.swift` `MetadataBoardSuggestionRow` | Gains the control and VM-6's waiting caption |
| Inherited row | Snowflake | Extend | `MetadataBoardView.swift` `MetadataBoardInheritedRow` | Gains the control at rest; its inherited reading is unchanged |
| Value text | Snowflake | Extend | `MetadataBoardView.swift` `MetadataValueText` (`italic`, `secondary`) | Draws a marked value as printed (the engine's text), as the inherited value does today |
| Waiting caption | Snowflake | Ship | `MetadataBoardView.swift` `MetadataBoardCaption` | "Supplied when saved": the board's one caption, as "From Source" uses it |
| Unknown confirm | Component | Ship | `pvConfirm(item:)` on `SourcePageView`, over `MetadataBoardDialogs` | The page's one metadata confirm, shared with the trash's clear confirm; not drawn in a sheet |
| Read-only details | Snowflake | Extend | `macos/App/Features/Sources/MetadataDetailsColumn.swift` `MetadataDetailsColumn` | Draws its values through `MetadataValueText` as today, which now reads the mark; no control |
| Status dots and legend | Snowflake | Ship | `MetadataBoardLabel`, `MetadataBoardLegend` | Unchanged; an unknown row has a value and so no dot |
| Sheets and the page | Component | Ship | `PVFormDialog`, `PVFormColumns`; `ArtifactSheet.swift`, `SourceGraphFormDialog.swift`, `CitationMetadataSheet.swift`, `SourcePageMetadataView.swift` | Unchanged widths and columns |

**Non-goals.** No new kit component but the Menu button. No Badge for a mark. No new row type. No mark on the Add field row, and no control on a row in edit. No change to the status dots, the legend or reorder; the Artifact and graph rows change only in VM-10's reading. No citation preview.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions (the control's place and weight in the row, any copy change) on the **Board** line here and in [`README.md`](README.md). S15-41's plan copies VM-1 – VM-10, VM-W1, the copy and the inventory, fills its macOS and Strings sections from the board, and moves from `Blocked — on board S15-D22` to `Planned`. When S15-41 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
