# S19-D9 — The composer's two columns

**Kind:** Claude Design board (**enhancement** of the Evidence graph board's Citation composer page: the Citation metadata sheet becomes a Metadata column beside the Citation column; the composer's Artifact menu takes the Citations control's row; the board's own small changes to the composer)
**Spike:** Provenencia Spike 19, Slice 4 — The Citation editor
**View:** the Citation composer, a page of the Evidence graph (one page)
**Implements later as:** PR **S19-17**
**Board:** agreed 2026-12-17. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer", frames `ce-1a` to `ce-6`. The board chose CE-4 (b), the accordion: at Regular one panel is open and the other a 44pt rail with its count and an unsaved dot, so there is no Hide and CE-6's Hide lines and copy do not apply; Done becomes "Return to graph" at the foot of the right-most open panel. Where this brief and the board differ, the board wins
**Review:** with the plan, in [`../prs/S19-17-composer-two-columns.review.md`](../../prs/S19-17-composer-two-columns.review.md)
**Depends on:** S19-D13 (archived): the composer as a page of the graph, its crumb "Citations"; S19-D8 (archived): the composer without Observations, Done in the Citation header
**Related:** working rule "The Citation editor keeps two columns beside the viewer at every width" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [feature §6](../../evidence-entry-on-cards.md#6-the-citation-editor); [`docs/ideas/metadata-board-redesign.md`](../../../../ideas/metadata-board-redesign.md) (the board's own UI, not this board); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**. The composer's page is on this board, after the Citations control's page: work on its frames there (`cg-1a`, `cg-1b`, `co-2` and the metadata sheet frames). Do not start a second composer page. The viewer, its strip and the Citation column's fields are kept as drawn unless a requirement below changes them.

## 1. Objective

The Citation composer edits one Citation: where it is on its Artifact and what it says. Today its metadata (Page, Column, Provider and the rest of the Citation's metadata board) is behind **Edit metadata…**, in a sheet over the page with its own **Save metadata**. A researcher reading the Artifact cannot see the metadata while they type it.

The board moves out of the sheet into a **Metadata column**: the viewer on the left, then the **Citation column** (the Citation's fields), then the **Metadata column**, at every window width. The Metadata column is the same board the Source page's Metadata section shows: each value saves when it is confirmed, with no Save of its own. It collapses, so a researcher on one screen gets the Artifact back.

Two smaller changes ride with it:

- The composer's **Artifact menu** shows the same row as the Citations control's Artifact menu.
- The board may bring its own **small changes** to the composer: a button moved, a column's width. Each is listed on the board (CE-10).

**What stays.** The viewer and its strip (pages, zoom, Find, the region tools, Clear); the Citation column's pickers, label, transcription with Auto Transcribe and Paste from selection, uncertain and its note, and the Delete · Save citation footer; Done in the pinned Citation header; the toolbar strip with the crumb "Citations"; the no-Artifact and load-failed pages; the Delete Citation… Impact sheet. The metadata board's own rows, editors, suggestions, marks and reorder are drawn as they are on the Source page.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Citation | One place on one Artifact (a page, a region) and what it says there: a label, a transcription and its metadata board. It belongs to one Evidence graph |
| Metadata board | A Citation's own values for metadata fields (Page "12", Column "2", Provider "FamilySearch"), plus the values it inherits from its Artifact, its graph and its Source, shown greyed with where they come from, and suggested fields with no value yet. The same board is on the Source page (Metadata section), the Artifact sheet and the graph form |
| Live board | A value saves when the researcher confirms it (Save on the row, Return); clearing a value or marking it unknown asks first. There is no Save for the whole board. A value typed and not confirmed is unsaved work: leaving the page asks "Discard changes?" as for the Citation's fields |
| New Citation | Not saved yet. Its board is a draft: the values it will inherit, and its own values typed before the first Save citation, which saves them with the Citation |
| Count | "2 own · 2 inherited", "2 own", "4 inherited", "None yet" (today's words beside Edit metadata…) |
| Artifact menu row (Citations control) | Thumbnail, the Artifact's title, Cover when it is the Source's cover, then `filename · KIND · size` (no line for an Artifact with no file), then the Citation count ("4 citations") |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Metadata column's header | Metadata, with the count as its meta ("2 own · 2 inherited") |
| Hide button (icon only; help and VoiceOver) | Hide metadata |
| Show button (icon only; help and VoiceOver) | Show metadata |
| Hide button's help while typed metadata is unsaved | Save or clear the metadata you typed before hiding it. |
| Board cannot be read, in the column | The Citation's metadata can't be shown. Go back to the graph and open the Citation again. |
| Discard confirm, naming the board | the changes to this citation's metadata |
| Add field (the board's own ghost button at its foot) | Add field (today's words) |

"Edit metadata…", "Citation metadata", the sheet's subtitle ("CIT-4QJ7R · Alderwick death notice. Saves on its own; …"), "no label" and "Save metadata" go with the sheet.

### 2.2 What this board is not

- The metadata board's own redesign: its rows, editors, reorder and suggestion rows ([idea](../../../../ideas/metadata-board-redesign.md)).
- Auto Transcribe's Cancel (S19-D12, S19-29).
- The Citations control, the cards and the graph's sheets.
- The Graph menu (S19-22).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-17** | CE-1 – CE-11, CE-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CE-1 | **Three parts, left to right, at every width.** The viewer, the Citation column, then the Metadata column at the pane's right edge. Nothing stacks at Regular. The Citation column keeps its pinned header with Done and its footer. |
| CE-2 | **The metadata line goes.** The Citation column has no Metadata line: no Edit metadata… button and no count under the label. The label is followed by the transcription. |
| CE-3 | **The Metadata column.** A pinned SectionHeader "Metadata" with the count as its meta and the Hide button as its action, level with the Citation column's header. Under it the Citation's board, as the Source page draws it, scrolling on its own under the header; the board's own ghost Add field button at its foot. Draw CIT-7K2QM's board: Page "12" own, Column "2" own, Published in "Ross Township register" inherited from the Source, Provider suggested with no value. |
| CE-4 | **It collapses.** Hide collapses the Metadata column; Show opens it again. Choose one, and draw it: (a) the Metadata column collapses to a narrow strip at the pane's right edge that names "Metadata" and its count, with Show as the Citations control's collapse button (secondary, medium, icon only), and the viewer takes the room; or (b) the two columns become an accordion: one column whose Citation and Metadata sections open one at a time, each header naming its section with the kit's DisclosureButton. Whichever you choose, the collapsed Metadata names its count and opens in one click, and Done stays visible. |
| CE-5 | **First state follows the width.** Until the researcher hides or shows it, the Metadata column is collapsed at Regular and open at Wide. Each width class then keeps the researcher's last choice, after quitting too. Label the frames "Regular: collapsed by default" and "Wide: open by default". |
| CE-6 | **Hide waits for typed metadata.** While a value typed in the board is not confirmed, or a value is saving, Hide is off and its help says "Save or clear the metadata you typed before hiding it." Draw the column with a row open in its editor, text typed, and Hide off. |
| CE-7 | **A new Citation.** The Metadata column shows the board the Citation will start with: the inherited values greyed, the suggested fields, and Add field. Values typed here are kept until Save citation, which saves them with the Citation; nothing writes before that. The header's meta counts them as today ("1 own · 4 inherited"). Draw it on the new-Citation frame (`co-2`) with Page "3" typed. |
| CE-8 | **Failures.** A board that cannot be read shows the error text in the column in place of the board ("The Citation's metadata can't be shown. Go back to the graph and open the Citation again."). A value that fails to save shows its error on its row, as on the Source page. Draw both as variants of the column alone. |
| CE-9 | **The Artifact menu row.** The composer's Artifact picker opens the Citations control's Artifact menu rows (§ 2 Artifact menu row): Cover on the cover Artifact, `filename · KIND · size`, the count. Its own row (the live page thumbnail, "PDF · 40 pages", "Image · 2400 × 3200") goes. Draw the picker open with three Artifacts, one the cover and one with no file. |
| CE-10 | **Small changes, listed.** Choose the widths of the Citation column and the Metadata column (today the Citation column is 440 pt), and move any button that reads better elsewhere. Constraints: at Regular with the Metadata column open the viewer keeps at least 360 pt; the Metadata column shows a field label of 20 characters, its value and its mark menu on one row without cutting the label; Done stays the page's one primary button and never scrolls away. Add a small labeled panel "Changes from today" listing each change (what moved, each column's width in pt) with the frame that shows it. |
| CE-11 | **No metadata sheet.** Delete every frame of the Citation metadata sheet ("Citation metadata", Save metadata) and the Edit metadata… line. |
| CE-W1 | **Wide.** The Metadata column is open by default; both columns keep their Regular widths; the viewer takes the extra width. Nothing is centred: the viewer is useful at any width. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Citation composer | The viewer, the Citation column, the Metadata column collapsed by default (CE-4's form) | The viewer, the Citation column, the Metadata column open by default | The viewer takes the extra width; the columns keep their widths; the Metadata column's first state differs, then each width keeps the researcher's choice |

---

## 5. Suggested frames

**Data** (as S19-D13; invent every record): Source "Ross Township parish register"; its Evidence graph "Default"; Artifact "Parish register, page 12" (a PDF, 40 pages, the Source's cover) with CIT-7K2QM "Household of John Hale" and CIT-4PX7D "Baptism of Thomas Hale"; Artifacts "Parish register, page 13" (a JPEG) and "Clerk's note" (no file).

| Frame | Requirement | Draw |
| --- | --- | --- |
| `ce-1a` | CE-1, CE-2, CE-4, CE-5 | Regular pane 1102 × 900 (with the toolbar strip, as `cg-1a`): CIT-7K2QM open, the Metadata column collapsed |
| `ce-1b` | CE-1, CE-3, CE-10 | Regular pane: the same, the Metadata column open |
| `ce-1c` | CE-W1, CE-3 | Wide pane 2296 × 1440 (with the strip, as `cg-1b`): the same, the Metadata column open |
| `ce-2` | CE-7 | Regular pane: a new Citation (`co-2` updated), the Metadata column open with the draft board, Page "3" typed |
| `ce-3` | CE-6, CE-8 | The Metadata column alone, three variants: a row open with typed text and Hide off; the board unreadable; a row's save error |
| `ce-4` | CE-9 | The Citation column's top, the Artifact picker open |
| `ce-5` | CE-10 | The "Changes from today" panel |

Update `cg-1a`, `cg-1b` and `co-2` into `ce-1a`, `ce-1c` and `ce-2` rather than copying them. Keep the no-Artifact, load-failed and Delete Impact frames as they are.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Metadata board | Feature chrome | Ship (moved) | `MetadataBoardView` (`Features/MetadataBoard/`), form placement | Drawn as on the Source page; its own Add field at its foot. Not redrawn |
| Metadata column's header | Component | Ship | `PVSectionHeader` with `meta:` and `actions:` | "Metadata", the count, Hide. Not a new header |
| Hide and Show | Component | Ship | `PVButton` icon only (chevrons, as the Citations control's Hide citations and Show citations) | Not a new disclosure control |
| Collapsed Metadata (strip or accordion header) | Snowflake | Extend (the composer page) | `Features/CitationComposer/` | Composed from SectionHeader or Button and the count text; no kit primitive for one call site |
| Clear and mark-unknown confirms | Recipe | Ship | `pvConfirm` with `MetadataBoardDialogs` | The Source page's confirms, word for word |
| Board errors | Component | Ship | `PVErrorText` | In the column, as the sheet showed its save error |
| Artifact picker | Feature chrome | Ship (shared) | `EvidenceGraphArtifactSelect` with `EvidenceGraphArtifactMenuRow` | The Citations control's row; the composer's own row goes |
| Citation column, Done, footer | Snowflake / Component | Ship | `CitationComposerEvidenceColumn`, `PVSectionHeader`, `PVButton` | As S19-D8 drew them, less the metadata line |
| Citation metadata sheet | Recipe use | Remove | `CitationMetadataSheet` (`pvFormDialog`) | Its frames go (CE-11) |

**Non-goals.** No new kit component. No second metadata board drawing: the column hosts the Source page's board. No Save for the board. No change to the viewer, the cards or the Citations control.

---

## 7. Handoff

When the board is agreed: record the frames and the "Changes from today" panel on the **Board** line. S19-17's plan copies CE-1 – CE-11, CE-W1, the widths and the inventory, and moves from `Blocked — on board S19-D9` to `Planned`. When S19-17 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
