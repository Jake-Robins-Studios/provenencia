# S20-D4 — The likeness viewer shows the PDF page a likeness was cut from

**Kind:** Claude Design board (**enhancement** of the likeness viewer's S20-D3 frames: the image band shows one PDF page, the likeness outlined; everything else in the viewer is unchanged)
**Spike:** Provenencia Spike 20, Batch 12 — The whole picture in the gallery viewer
**View:** the likeness viewer (the panel a Person page's gallery tile opens)
**Implements later as:** PR **S20-32**
**Board:** agreed 2026-12-17. The [Person Detail board](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ) (only the user can open it), page "Person Detail - Gallery", two sections after S20-D3's: "Likeness viewer — the PDF page, Regular beside Wide" (`pp-1a`, `pp-1b`) and "Likeness viewer — the PDF page, the band alone" (`pp-2a` pointer off, `pp-2b` pointer over, `pp-3` page 14 of the same PDF), with the VoiceOver note beside pp-2. The board draws what the brief asked, with sample record rows ending "image 12" and "p. 14". Its note gives the photo's value in S20-D3's draft words ("Whole photo, the likeness is outlined"); the app keeps S20-31's shipped "Whole photo the likeness was cut from". the plan's § 6 macOS describes each frame in words
**Review:** with the plan, in [`../prs/S20-32-gallery-viewer-pdf-page.review.md`](../../prs/S20-32-gallery-viewer-pdf-page.review.md)
**Depends on:** S20-D3 (agreed 2026-12-16)
**Related:** working rules "(Batch 12) Go decides whether a picture has a whole view", "(Batch 12) The outline is the user's 2026-12-03 call" and "(Batch 12) A PDF shows one page, never a PDF viewer" in [`../deployment-plan.md`](../deployment-plan.md#batch-12--the-whole-picture-in-the-gallery-viewer); [the design](../gallery-viewer-whole-image.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add the PDF-page frames beside S20-D3's whole-photo frames. Do not redraw the Person page, its gallery tiles, or the viewer's title row, record row and footer. Keep S20-D3's frames and the crop frame as they are.

## 1. Objective

The likeness viewer (S20-D3) shows the whole photo a likeness was cut from, with an outline round the likeness on hover and on keyboard focus. A likeness can also be cut from a **page of a PDF**, such as a scanned parish register or a newspaper. Today the viewer shows that likeness's crop.

This board shows the **one page** the likeness was cut from, drawn as a picture, fitted in the band, with the same outline. It is not a PDF viewer: no page controls, no scrolling, no other page.

**What stays.** Everything S20-D3 left: the panel, title row, counter, step buttons, record row (which already names the page, "image 12" or "p. 12"), footer, band height, the outline's look and when it shows, stepping, the spinner, the crop fallback.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Likeness on a PDF | A region a researcher drew on one page of a PDF Artifact in the composer, saved with a crop (the tile's image) |
| The page | The page the likeness's Citation cites. Drawn as one still picture, at most 2048 pixels on its long edge, white like the paper, turned the way the composer shows it |
| The outline | The bounding box of the drawn region on that page, as on a photo |
| Neighbours | Two likenesses cut from the same page show the same page; one cut from another page of the same PDF shows its own page |
| No page to show | The Citation names no page, its region can no longer be read, or the page cannot be drawn: the band shows the crop |

### 2.1 Copy

| Where | Text |
| --- | --- |
| VoiceOver label of the page | "Likeness 2 of 5, from {citation line}" (as today) |
| VoiceOver value of the whole page | "Whole page the likeness was cut from" (user, 2026-12-17) |
| VoiceOver value of a whole photo | "Whole photo the likeness was cut from" (as S20-D3) |

### 2.2 What this board is not

- A PDF viewer: page controls, a page field, scrolling between pages, text selection, links.
- A zoom or pan, a toggle between the crop and the page, a dimmed surround, a page number in the band.
- PDF thumbnails on the gallery tiles (the tiles keep the crop).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-32** | PP-1 – PP-5, PP-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| PP-1 | **The page.** When the likeness was cut from a PDF page, the band shows that page as a picture, fitted inside the band's middle column, centred, aspect kept, white on the band's sunken surface. Draw a portrait page of a scanned parish register with three entries, each with a small photograph pasted beside it. |
| PP-2 | **The outline.** On hover, and on keyboard focus with Keyboard navigation on, the 2pt accent box of S20-D3 is drawn on the likeness's box on the page. Draw the band with the pointer over the page and the box round the second entry's photograph. |
| PP-3 | **Stepping across pages.** The next likeness, cut from another page of the same PDF, shows that page with its own box. Draw it. |
| PP-4 | **The crop when there is no page.** As S20-D3's crop state; draw nothing new. |
| PP-5 | **VoiceOver.** Label as today, value "Whole page the likeness was cut from". No frame; a small labelled note beside `pp-2`. |
| PP-W1 | **Wide.** As S20-D3: the panel keeps its Wide width and its taller band; the page fits the taller band. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Likeness viewer | The panel at its Regular width, band 440pt high | The panel at its Wide width, band 950pt high | Nothing: the page fits the taller band; the panel is a sheet and keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): Person "Johann Weber"; Source "St. Michael parish register, 1880–1899"; Artifact ART-9QX2M "Register volume 4", a PDF of scanned pages; likeness 2 of 5 on page 12, the photograph beside the second entry; likeness 3 of 5 on page 14, a photograph at the foot of the page.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `pp-1a` | PP-1, PP-2 | Regular pane 1102 × 900: the viewer over the Person page, "2 / 5", page 12 with the pointer over it and the box; the record row ends "image 12" |
| `pp-1b` | PP-W1 | Wide pane 2296 × 1440: the same |
| `pp-2` | PP-2, PP-5 | The band alone: pointer off (no box), pointer over (box). Beside it the VoiceOver note. Keyboard focus is S20-D3's `lv-2c`; do not redraw it |
| `pp-3` | PP-3 | The band alone on "3 / 5": page 14, the box at the foot of the page |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The likeness viewer | Snowflake (Features/Conclusions) | Ship | `ConclusionPictureViewer` in a `PVPanel` | Unchanged |
| Whole page | SwiftUI `Image` | Ship | `ConclusionPictureViewer.imageContent` | The same fitted image the photo uses, given the drawn page |
| Likeness outline | Snowflake | Ship | `ConclusionPictureViewer.imageContent` | S20-D3's 2pt `PVColor.accent` box, unchanged |
| Step buttons, spinner, fallback crop | Component / platform / snowflake | Ship | `PVIconButton`, `ProgressView`, `CachedThumbnail` | As today |

**Non-goals.** No new kit component. No page control, page badge, caption or legend.

---

## 7. Handoff

When the board is agreed: record the frames and any change the board made on the **Board** line. S20-32's plan copies PP-1 – PP-5, PP-W1, the copy and the inventory, and moves from `Blocked — on board S20-D4` to `Planned`. When S20-32 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
