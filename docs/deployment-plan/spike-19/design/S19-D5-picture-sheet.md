# S19-D5 — The picture sheet from a card's row

**Kind:** Claude Design board (**enhancement** of the Evidence graph board: add the picture sheet over the graph, the row behind it and the row's refusal; the S19-D3 card frames and the S19-D4 value sheet frames are unchanged)
**Spike:** Provenencia Spike 19, Slice 3 — Entry on the cards
**View:** the Evidence graph (a sheet over it, and the card's open row behind the sheet)
**Implements later as:** PR **S19-12**
**Board:** not yet drawn. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D5", frames `ps-1` – `ps-6`.
**Review:** with the plan, in [`../prs/S19-12-picture-sheet.review.md`](../prs/S19-12-picture-sheet.review.md)
**Depends on:** S19-08 (landed #1238), S19-10 (landed #1246), S19-11 (landed #1252): the card, its open row, the error panel and the S19-D4 value sheet as built (frames `cd-1a` – `cd-9`, `vs-1` – `vs-5`); S19-32 (landed #1257): the picture-drawing rules leave the composer
**Related:** working rules "The row's key flow…" and "One Observation entry model, not a copy" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Pictures open a tight sheet with a draw tool"); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Design system layers:** [`docs/design-system-layers.md`](../../../design-system-layers.md)
**Skill:** [`add-design-brief`](../../../../.agents/skills/add-design-brief/SKILL.md); [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md); [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md)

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

This brief is an **enhancement**: add the picture sheet, the row behind it and the row's refusal. Do not redraw the card, the canvas, the Citations control, the header or the S19-D4 value sheet. Do not redraw the Citation composer: its viewer looks exactly as it does today.

## 1. Objective

A Person's **Likeness**, or an Event's or Place's **Picture**, is a region of the cited page and the image cut from it: the person's portrait in a photo, a drawing of a church on a newspaper page. Today it is drawn only in the Citation composer. This board draws the **picture sheet**: picking a picture Property in a card's open row opens a sheet over the graph that shows the selected Citation's page, with zoom and the rectangle tool, and nothing else of the composer. The researcher draws the region and saves; the card shows the new picture row and opens a fresh Add property row, as the value sheet does. A double-click on a saved picture row opens the same sheet with the saved region drawn.

The sheet is **locked to the Citation's page**: a picture must lie on its Citation's page, so the sheet offers no page change. A PDF Citation saved with no page, or a Citation whose file cannot take a drawn region (audio, video, a file the app cannot show), cannot take a picture: the row refuses with a reason and no sheet opens.

**What stays.** The card and its rows as S19-D3 drew them, the saved picture row's image tile (S19-D3 CD-4) included. The value sheet's header, footer, width rules and the row's stand-in behind it (S19-D4). The composer's viewer.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Picture Properties | Person: Likeness. Event: Picture. Place: Picture. Each takes more than one value |
| A picture | A rectangle on the Citation's page (or on the whole photo, for an image file) and the image cut from it, up to 2,048 px on its long edge. Save cuts and stores the image |
| The Citation's page | A Citation on a PDF names one page. The picture's rectangle must lie on that page. A Citation on a photo has no page: the photo is the page |
| The Citation's region | A Citation may have its own region on the page (the household's lines). "Use the citation's region" makes the picture the rectangle around it |
| Viewer | The app's Artifact viewer: the page fitted, zoom in and out, scroll and pinch to pan and zoom, region tools that draw when turned on. In the sheet the only region tool is the rectangle |
| Negative | The sheet has no Negative checkbox (user, 2026-12-11). A picture row saved from the card is positive |
| Card behind | The card stays on screen behind the sheet with its row open, as behind the value sheet (S19-D4 VS-6) |
| Save | One write. The card then shows the saved picture row and, for a new row, a fresh Add property row with the cursor in it |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Sheet title | The Property's name: "Likeness", "Picture" |
| Sheet subtitle | The Subject's name: "John Hale" |
| Confirm, new row and edit | Save |
| Cancel | Cancel |
| Whole-file shortcut | "Use the whole page" on a PDF; "Use the whole photo" on an image |
| Citation-region shortcut | "Use the citation's region", shown only when the Citation has a region |
| Hint while nothing is drawn | "Choose the rectangle tool, then drag around the picture." |
| The saved region no longer fits the Citation's page (an edit) | "This region no longer matches the citation's page. Draw it again." |
| The file is not showing (missing, unreadable) | "Draw is unavailable: the file is not showing in the viewer" |
| The cut failed | "The region could not be cut from the file. Check that the file is still in the project, then draw it again." |
| Row refusal: a PDF Citation with no page | "This citation has no page in the file. Set its page in the composer to add a picture." |
| Row refusal: a file that cannot take a region | "Pictures are drawn on a PDF page or a photo. This citation's file is neither." |
| Discard question on Cancel or Escape with a region drawn | The kit's "Discard changes?" confirm, its own words |
| A failed save | The engine's message in a danger Callout, as the value sheet shows it |

### 2.2 What this board is not

- The Citation composer's viewer, its picture dialog or its drawing band: they stay as they are until S19-16 removes the composer's picture drawing.
- A preview thumbnail of the image to save, or its caption (user, 2026-12-11): the rectangle on the page is the preview.
- Changing the page, setting the Citation's page, Find, the composer's Clear menu, the L-shape, circle and freeform tools.
- The value sheet (S19-D4), the Connect sheet (S19-D7), the Move to Citation sheet (S19-D6).
- The card's saved picture row's look (S19-D3 CD-4) and the person's gallery.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-12** | PS-1 – PS-9, PS-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| PS-1 | **The property list offers pictures.** The open row's property list (S19-D3 CD-8, S19-D4 VS-1) now lists Likeness on a Person and Picture on an Event or Place, in the same order rules and with the same sheet mark as names and dates. Draw "lik" typed with Likeness highlighted. |
| PS-2 | **The picture sheet.** Return on a picture Property opens a sheet over the graph: § 2.1's title and subtitle; a tool strip; the Citation's page in the viewer, fitted, filling the sheet's body; Cancel and Save. The tool strip holds, in order: zoom out, the zoom percent, zoom in; the rectangle tool (off when the sheet opens; user, 2026-12-11); § 2.1's shortcut buttons. It holds no page arrows, page field, Set page, Find or Clear. The board decides whether the strip names the page as plain text ("Page 23 of 40") or not at all; record the choice on the Board line. Draw it on a PDF page with nothing drawn yet, the hint showing. |
| PS-3 | **Drawing.** With the rectangle tool on, a drag on the page draws the picture's rectangle, as the composer's viewer draws a region; drawing again replaces it. The two shortcut buttons set the rectangle at once. The rectangle stays drawn on the page while the researcher zooms and pans. Save is off until a rectangle is drawn and its image can be cut; on an unchanged edit Save closes the sheet and writes nothing, as the value sheet does. Escape with the tool on turns the tool off; Escape with it off is Cancel. Draw the rectangle drawn around John Hale's portrait, Save on. |
| PS-4 | **A photo.** On an image file the sheet shows the whole photo, no page, and the whole-file shortcut reads "Use the whole photo". Draw it. |
| PS-5 | **Problems in the sheet.** A file that is not showing (missing, unreadable) or a cut that failed shows § 2.1's words in a Callout above the page; Save stays off. On an edit whose saved region no longer fits the Citation's page, the region is not drawn and a warning Callout says so (§ 2.1); Save waits for a new rectangle. The viewer's own loading and empty states show inside the page area. Draw the three Callouts, the Callout alone, in one small section. |
| PS-6 | **Saving and a failed save.** Save shows the kit's running state while the image is cut and the write runs. A failed save keeps the sheet open with the rectangle kept and the message in a danger Callout above the buttons, as the value sheet does. Draw the failure. |
| PS-7 | **The row behind the sheet.** While the sheet is open the card's row stays open in its value step with S19-D4's stand-in: "In the sheet" for a new row; for an edit, the saved picture's image tile, muted. The card stays live. Draw the card behind the sheet on an edit of John Hale's Likeness. |
| PS-8 | **The row refuses.** Return on a picture Property when the selected Citation is a PDF Citation with no page, or its file cannot take a region: no sheet opens. The row goes back to its property step with the Property kept and § 2.1's refusal in the card's floating error panel (S19-D3 CD-11); typing clears it. A saved picture's own Citation can lose its page later (in the composer): a double-click on that row opens the sheet with the first refusal in a warning Callout above the page, the rectangle tool off and Save off. Draw both refusals on a new row, the panel alone. |
| PS-9 | **Leaving and after Save.** Cancel and Escape close the sheet; with a rectangle drawn the kit asks "Discard changes?" first. After Cancel a new row goes back to its property step, the Property kept (S19-D4 VS-7); an edit closes reading as it did. After Save a new row becomes a saved picture row with its image tile (S19-D3 CD-4) and a fresh open row opens under it; an edit closes showing the new image. Draw the card after a new row's save. |
| PS-W1 | **Wide.** The sheet is larger at Wide, so the page reads larger: the page is the sheet's content, and a canvas takes the width when it shows more (rule 3). The tool strip, Callouts and footer keep their Regular arrangement. The board picks the sheet's size at each width; record it on the Board line. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph with the picture sheet | The sheet centred over the window, as large as reads a census page at fit; the live card behind it | A larger sheet, the page drawn larger; the canvas behind shows more cards | The page area grows; the strip, Callouts and footer do not change |

---

## 5. Suggested frames

**Data** (invent every record): the S19-D3 board's John Hale card on Page 23 (a PDF, 40 pages), `CIT-7K2QM` "Household of John Hale" selected, with its own region around the household's lines; rows Age 42, Occupation Farmer, Birth date abt. 1838, Likeness. For PS-4, a second Artifact "Hale family portrait" (a photo) with Citation `CIT-5RT2K`.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `ps-1` | PS-1 | The card alone: the open row's property list with "lik" typed, Likeness highlighted |
| `ps-2a` | PS-2, PS-3, PS-7 | Regular pane 1102 × 900: the picture sheet over the graph, a rectangle drawn on Page 23, the rectangle tool on, Save on; John Hale's card live behind it with the new row's stand-in |
| `ps-2b` | PS-W1 | Wide pane 2296 × 1440: the same |
| `ps-3` | PS-2, PS-4 | The sheet alone, two states: Page 23 with nothing drawn and the hint; the family portrait photo with "Use the whole photo" |
| `ps-4` | PS-5, PS-6, PS-8 | Callouts alone, one small section: the file not showing; the cut failed; the region no longer matches; the edit's no-page refusal; Save running; a failed save |
| `ps-5` | PS-7, PS-8 | The card alone: the row behind the sheet on an edit (muted image tile); the two refusals in the error panel on a new row |
| `ps-6` | PS-9 | The card alone: after Save on a new row (saved Likeness row, fresh open row) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The picture sheet | Recipe | Ship | `PVFormDialog` through the graph's one `pvFormDialog` (`EvidenceGraphView`), as the value sheet is | Same header, footer, running state and dirty confirm as S19-D4. Not a second sheet presenter, not a custom panel |
| The viewer panel: tool strip over the page | Recipe | New | `macos/App/Features/ArtifactViewer/`; first call site the composer's viewer pane (`CitationComposerViewerPane`), second call site this sheet | The composer's strip-and-canvas shell, made one panel with two callers. The composer passes its page controls, Set page, Clear and Find; the sheet passes none. The composer's look does not change |
| Zoom, page and region tools | Component | Extend | `ArtifactViewerToolChrome` (`Features/ArtifactViewer/ArtifactViewer.swift`) | Page arrows, page field and Set page become optional; the zoom group and the rectangle radio (a `PVIconButton`) as they are |
| The page | Component | Ship | `ArtifactViewer` with its PDF and image viewports | Its loading and empty states as they are |
| Shortcut buttons | Component | Ship | `PVButton` ghost, small, the composer's words | Not a segmented control or a menu |
| Hint, problems, save error | Component | Ship | `PVCallout` (info, warning, danger) | As the composer's drawing band and the value sheet use it |
| Discard question | Recipe | Ship | The form dialog's own dirty confirm | Not a custom alert |
| The row's refusal | Snowflake | Ship | The canvas kit's floating error panel (S19-08) | The message only; the row keeps its Property |
| The open row behind the sheet | Snowflake | Extend | `EvidenceCardOpenRowLayout` (S19-D4 VS-6's stand-in) | For an edit, the image tile muted in place of the value |
| Property list's sheet mark | Snowflake | Ship | S19-D4 VS-1's mark | The same mark as names and dates |

**Non-goals.** No new kit component. No preview thumbnail. No page change in the sheet. No Negative checkbox. No change to the composer's viewer.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line (the sheet's size at Regular and Wide, PS-2's page label or none, the place of the hint and the shortcut buttons). S19-12's plan copies PS-1 – PS-9, PS-W1, the copy and the inventory, and moves from `Blocked — on board S19-D5` to `Planned`. When S19-12 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
