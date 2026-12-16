# S20-D1 — The Artifact sheet's edit mode, with and without a file

**Kind:** Claude Design board (**enhancement** of the Artifact sheet: add the File field to its edit mode; the add mode's frames are unchanged)
**Spike:** Provenencia Spike 20, Batch 10 — A file for an Artifact made without one
**View:** the Artifact sheet ("Edit ART-…") over the Source page
**Implements later as:** PR **S20-29**
**Board:** agreed 2026-12-12. The Source Detail board, https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK (only the user can open it), page "Artifacts", section "Artifact sheet — its file", frames `af-1a`, `af-1b`, `af-2`, `af-3`, `af-4a`, `af-4b`. The board draws what the brief asked: the File field first in the left column; the kept name in a read-only mono Input with the hint under it; `af-3` draws the field empty, refused and not attached, and the lost-reply toast; `af-4a` and `af-4b` the row before and after. Its file caption and its add-mode refusal sentence are board sample text: the app keeps its own strings
**Review:** with the plan, in [`../../prs/S20-29-artifact-sheet-adds-file.review.md`](../../prs/S20-29-artifact-sheet-adds-file.review.md)
**Depends on:** —
**Related:** working rule "(Batch 10) An Artifact's file is attached once" in [`../deployment-plan.md`](../../deployment-plan.md#batch-10--a-file-for-an-artifact-made-without-one); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add the File field to the edit mode's frames and remove the Add file dialog's frames. Do not redraw the add mode, the Source page, or the Artifact rows.

## 1. Objective

On a Source page, each Artifact is a row: a 64pt preview, its label, ref, description and graph line, its copy details, then Use as thumbnail, Edit, Move and Delete. Edit opens the **Artifact sheet** titled "Edit ART-…": Label, Description and Evidence graphs on the left, Artifact metadata on the right. Adding an Artifact opens the same sheet titled "Add artifact", whose left column starts with a **File** field: Choose file…, a drop area, the chosen file's name and Remove.

Today an Artifact added with no file can get one only by clicking its row's placeholder preview, which opens a small separate **Add file** dialog ("First attach", Attach file). The edit sheet has no File field. This board gives the edit sheet the add sheet's File field for an Artifact with no file, shows the file's name, read-only, for an Artifact that has one, and retires the Add file dialog: the placeholder preview opens the edit sheet at its File field.

**What stays.** The add sheet as it is. The sheet's width, columns, Label, Description, Evidence graphs and Artifact metadata. The row's look; only where its placeholder click goes changes.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Artifact | One copy of a record used as evidence: a scan, a PDF, or a physical item with no file ("physical only") |
| A file is attached once | An Artifact that has a file keeps it. A better scan becomes a new Artifact. The sheet never replaces or removes a file |
| One Save | Save writes the label, description, graph links and metadata, then copies the file into the project as a second write. When the file is refused, the other changes stay saved and the sheet stays open on the file's message |
| Refused file | A file the app or the engine will not take (a spreadsheet, a file over 512 MB, two files dropped at once). The File field shows a warning Callout under the file's name, as the add sheet does today |
| Damaged file | An Artifact whose file record is unreadable shows the placeholder preview; it counts as having a file and is shown read-only |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Sheet title, edit | "Edit ART-7HQ2M" (as today) |
| Confirm, edit | Save artifact (as today) |
| File field label | File (the add sheet's) |
| File field idle hint, edit, no file | "Drop a file here, or choose one" |
| File field, Artifact with a file | The file's name, read-only; hint "Once this artifact has a file it keeps it — a better scan becomes a new artifact." |
| A refused file | The add sheet's refusal Callout, its own words |
| The file did not attach (another failure) | Title "The file wasn’t attached"; body "{engine message} Choose Save artifact to try the file again." |
| The label saved, its reply was lost, the file not tried | Warning toast "The file wasn’t attached" / "Your changes to the artifact were saved without {name}. Choose Add file on it to add the file." |
| Toast after a Save that attached a file | "File attached" / "{name} was ingested into the project." (the Add file dialog's toast) |
| Placeholder preview tooltip and VoiceOver | "Add file" / "Add a file to ART-…" (as today) |

### 2.2 What this board is not

- Replacing or removing an Artifact's file.
- Any change to the add sheet's frames.
- The row's look, the page's drop target ("Release to add an artifact with this file"), or the file's Open action.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-29** | AF-1 – AF-6, AF-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| AF-1 | **The File field in edit mode, no file.** "Edit ART-…" on an Artifact with no file shows the File field at the top of the left column, above Label, as the add sheet places it: Choose file…, the drop area with the edit idle hint (§ 2.1), and once a file is chosen its name and Remove. Draw it empty, and with "1911-census-p23.jpg" chosen. |
| AF-2 | **The File field in edit mode, with a file.** "Edit ART-…" on an Artifact that has a file shows a File field in the same place holding the file's name in a read-only input, with the § 2.1 hint under it. No Choose file…, no drop area, no Remove. Draw it with "1911-census-p23.jpg". |
| AF-3 | **A refused file.** A refused file in edit mode shows the add sheet's refusal Callout under the file's name, and Save artifact is off until another file is chosen or the file is removed. Draw a refused spreadsheet ("notes.xlsx"). |
| AF-4 | **The file did not attach.** When the file failed for a reason other than a refusal, the sheet stays open with every other change saved and the § 2.1 "wasn’t attached" Callout under the file's name; Save artifact is on and tries the file again. Draw it. |
| AF-5 | **The placeholder preview opens the sheet.** Clicking a fileless row's placeholder preview opens "Edit ART-…" with the File field in view and nothing focused. The Add file dialog is gone. Draw the row's preview with its "Add file" tooltip beside the sheet it opens; delete the Add file dialog's frames. |
| AF-6 | **Save.** Save artifact runs the kit's running state across both writes. After a Save that attached a file the sheet closes, the row shows the file's thumbnail and the new label, and § 2.1's toast shows. Draw the row after the Save, and the toast once. |
| AF-W1 | **Wide.** The sheet keeps its Regular width, centred over the window; the Source page behind it is the Wide page. Nothing else changes at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Artifact sheet, edit | 880pt sheet centred over the Source page | The same sheet at the same width over the Wide Source page | Nothing: a form keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): Source "SRC-4KD2P · 1911 census, Leeds, household 23"; Artifact ART-7HQ2M "Page 23" with no file, in the Evidence graph "Default"; Artifact ART-9PX4C "Page 24" with "1911-census-p24.jpg".

| Frame | Requirement | Draw |
| --- | --- | --- |
| `af-1a` | AF-1 | Regular pane 1102 × 900: "Edit ART-7HQ2M" over the Source page, File field with "1911-census-p23.jpg" chosen, label edited to "Page 23, front" |
| `af-1b` | AF-W1 | Wide pane 2296 × 1440: the same |
| `af-2` | AF-2 | The sheet alone: "Edit ART-9PX4C" with its file read-only |
| `af-3` | AF-1, AF-3, AF-4 | The File field alone, one small section: empty (edit idle hint); refused ("notes.xlsx"); not attached |
| `af-4` | AF-5, AF-6 | The ART-7HQ2M row: its placeholder preview with the "Add file" tooltip; after the Save, its thumbnail and "Page 23, front"; the toast |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The Artifact sheet | Snowflake (Features/Sources) | Extend | `PVFormDialog` through `artifactSheet` (`macos/App/Features/Sources/ArtifactSheet.swift`) | The same sheet in both modes; edit mode gains the File field |
| File choose and drop row | Snowflake | Ship | `IngestFileDropRow` (`macos/App/Features/Sources/IngestFileDropRow.swift`) | Choose file…, drop area, name, Remove and the refusal Callout. The add sheet's row, not a second one |
| File field | Component | Ship | `PVField` | Label "File", as the add sheet's |
| Kept file name | Component | Ship | `PVInput(isReadOnly: true, mono: true)` in a `PVField` with a hint | A read-only value is a read-only Input, as the Source type's key field shows its key; not a new label style |
| Refused and not-attached messages | Component | Ship | `PVCallout` warning, drawn by `IngestFileDropRow` | As the add sheet |
| Toast | Component | Ship | `PVToast` | The Add file dialog's words |
| Add file dialog | Snowflake (Features/Sources) | Remove | `SourcePageView` `pvFormDialog(isPresented: addFilePresented…)`, `SourcePageArtifactsView.addFileForm` | Its frames and its info Callout go |

**Non-goals.** No new kit component. No second file field. No file replace or remove control.

---

## 7. Handoff

When the board is agreed: record the frames and any change the board made on the **Board** line. S20-29's plan copies AF-1 – AF-6, AF-W1, the copy and the inventory, and moves from `Blocked — on board S20-D1` to `Planned`. When S20-29 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
