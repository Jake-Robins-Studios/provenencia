# S19-D8 — The composer without Observations

**Kind:** Claude Design board (**enhancement** of the Citation composer's board: the composer's frames lose the Observations column and every Observation dialog, and Regular takes Wide's arrangement; the viewer and the Citation's fields stay as drawn)
**Spike:** Provenencia Spike 19, Slice 4 — The Citation editor
**View:** the Citation composer (one page)
**Implements later as:** PR **S19-16**
**Board:** agreed 2026-12-16. The composer's board, https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc, file `Citation Composer`, section "S19-D8 · The composer without Observations", frames `co1a` (Regular, CIT-7K2QM open), `co1b` (Wide), `co2` (Regular, new Citation: no Delete) and `co3` (Regular, the Citation menu with each Citation's count). The implementer opens the link. The viewer sits beside the 440 pt Citation column at both widths; Done is the pinned Citation header's action; the metadata sheet and viewer frames below are carried over unchanged
**Review:** with the plan, in [`../prs/S19-16-observations-leave-composer.review.md`](../../prs/S19-16-observations-leave-composer.review.md)
**Depends on:** S19-D2 (archived): the composer still opens as a page; S19-D3, S19-D5, S19-D7 (agreed): Observations are entered on the cards, pictures in the picture sheet, connections in the Connect sheet
**Related:** working rule "Observations are entered on the cards; the composer edits only the Citation" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [feature §1, §6](../../evidence-entry-on-cards.md#6-the-citation-editor); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement** that removes: take the Observations column and every Observation dialog off the composer's existing frames, give Done a new place, and draw Regular as Wide is arranged (no stacked form). Do not redesign the Citation's fields, the pickers, the viewer or its strip: the two-column Citation editor is a later brief (S19-D9).

## 1. Objective

A researcher now records Observations on the Evidence graph's cards, pictures in the picture sheet and connections in the Connect sheet. The Citation composer keeps one job: editing the Citation itself, where on the Artifact it is and what it says (feature §1).

So the composer loses its right-hand **Observations** column (the subject groups, each saved line with its Edit, Duplicate and Delete, Add observation, the "No observations yet" empty state) and every dialog that column opened: **New observation**, **Edit observation**, the **Add term** and **New subject** dialogs, and the band the viewer showed while a picture was drawn. The viewer takes the room the column held.

**Done** lived in that column's header. It moves, and stays one click away at both widths.

**What stays.** The Artifact viewer and its strip (pages, zoom, Find, the region tools, Clear); the Artifact and Citation pickers with their counts; the label, metadata line and Edit metadata; the transcription with Auto Transcribe and Paste from selection, uncertain and its note; the description; Delete and Save citation in the form's footer; the no-Artifact and load-failed pages; the Delete Citation… Impact sheet.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Citation | One place on one Artifact (a page, a region) and what it says there: a label, a transcription, a description, notes and its metadata board. It belongs to one Evidence graph |
| Observations of a Citation | Rows on the graph's cards that cite it. The composer no longer lists them; the Citation picker still shows each Citation's count ("3 observations"), as the Citations control does |
| Where Observations are entered | On a card (Add property), in the value sheet (a name, a date), in the picture sheet (a picture), in the Connect sheet (a connection) |
| Done | Leaves the composer for the Evidence graph, where the Citation last open is selected in the Citations control |
| Save citation | Saves the Citation's fields and returns to the graph with the Citation selected, with a toast naming it ("Saved CIT-7K2QM") |
| Delete | Delete Citation… through the Delete Impact sheet: allowed with no Observations, a notice listing them otherwise. Its rows open the graph |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Done | Done (unchanged) |
| Footer | Delete · Save citation (unchanged) |
| Column title (Wide) | Citation, with the Artifact's Citation count as meta ("4 citations"), unchanged |

No new copy. "Observations", "Add observation", "No observations yet", "New observation", "Edit observation", "Add term", "New subject" and the drawing hint go with their frames.

### 2.2 What this board is not

- The two-column Citation editor and the metadata board in a column (S19-D9, S19-17).
- The composer as a page of the Evidence graph and its crumb "Citations" (S19-D13, S19-28).
- Auto Transcribe's Cancel (S19-D12, S19-29).
- Any change to the cards, the Citations control or the graph's sheets.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-16** | CO-1 – CO-5, CO-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CO-1 | **No Observations column.** The composer has no Observations column at either width: no section header "Observations", no Add observation, no subject groups or saved lines, no "No observations yet". Nothing replaces the column. |
| CO-2 | **Regular: the viewer beside the Citation column, as at Wide.** Below 1600 pt the stacked layout goes: the viewer on the left, the 440 pt Citation column at the right edge (about 660 pt of viewer in the 1102 × 900 frame). The column holds the pickers, label and metadata line, transcription, description and the Delete · Save citation footer, in Wide's order. |
| CO-3 | **Wide: the viewer beside the Citation column.** From 1600 pt the viewer fills the pane left of the Citation column, which keeps its 440 pt width and sits at the pane's right edge. |
| CO-4 | **Done moves.** Done is the page's one primary button, the action of the **Citation** section header (title, Citation count, Done), which is pinned above the form at both widths: atop the Citation column, above the pickers. The form scrolls under it; Done never scrolls away, never sits in the viewer, its strip or the footer. |
| CO-5 | **No Observation dialogs or drawing band.** Delete from the board every frame of the New observation and Edit observation dialogs, the Add term and New subject dialogs, the depiction preview and caption inside them, and the viewer's drawing band ("Drag a rectangle around the picture" with Cancel). The viewer's region tools are the Citation's own at all times (rectangle, ellipse, freeform). |
| CO-W1 | **Wide.** As CO-3: the viewer takes the extra width, the Citation column keeps its measure. Nothing is centred: the viewer is useful at any width. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Citation composer | The viewer, then the 440 pt Citation column at the right edge, its pinned header holding Done | The same, the viewer wider | Only the viewer's width changes; the stacked form and the Observations column are gone |

---

## 5. Suggested frames

**Data** (invent every record): Source "Ross Township parish register"; Artifact "Parish register, page 12" (a PDF, 40 pages) with Citations CIT-7K2QM "Household of John Hale" (page 12, a rectangle around the entry; 3 observations) and CIT-4PX7D "Baptism of Thomas Hale" (page 12; no observations); the transcription "Thomas, son of John Hale and Mary Ward, baptised 4 March 1838".

| Frame | Requirement | Draw |
| --- | --- | --- |
| `co-1a` | CO-2, CO-4 | Regular pane 1102 × 900: CIT-7K2QM open, the viewer then the Citation column, Done in its pinned header |
| `co-1b` | CO-3, CO-4, CO-W1 | Wide pane 2296 × 1440: the same Citation, the viewer then the Citation column, Done in its header |
| `co-2` | CO-4 | Regular pane: a new Citation (no Citation open, "New citation — not saved yet" in the picker), Done in the same place |

Delete the older composer frames that show the Observations column or any dialog CO-5 names. Keep the no-Artifact and load-failed frames, and the Delete Impact frames, as they are.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Observations column | Snowflake | Remove | `CitationComposerObservationsColumn` (`CitationComposerSubjectGroups.swift`) | Nothing replaces it |
| New observation / Edit observation dialogs | Recipe | Remove | `PVFormDialog` hosting `CitationComposerAuthoringBox`, `CitationComposerEditSheet` | Entry is on the cards and their sheets |
| Add term, New subject dialogs | Recipe | Remove | `PVFormDialog` in `CitationComposerView` | The card's New term… sheet and the add-card toolbar do these |
| Drawing band | Snowflake | Remove | `CitationComposerViewerPane.drawingBand` | The picture sheet draws pictures |
| Done | Component | Ship (moved) | `PVButton` primary, small | Not a second Done; not an IconButton |
| Citation header | Component | Ship | `PVSectionHeader` with `actions:` | Pinned above the form at both widths; Done is its action |
| Stacked form | Snowflake | Remove | `CitationComposerEvidenceColumn.panelForm` | The `.side` column at every width |
| Viewer | Recipe | Ship | `ArtifactViewerPanel` | Unchanged; takes the freed width |

**Non-goals.** No new kit component. No replacement content where the column was. No change to the form's fields.

---

## 7. Handoff

When the board is agreed: record the frames on the **Board** line. S19-16's plan copies CO-1 – CO-5, CO-W1 and the inventory, and moves from `Blocked — on board S19-D8` to `Planned`. When S19-16 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
