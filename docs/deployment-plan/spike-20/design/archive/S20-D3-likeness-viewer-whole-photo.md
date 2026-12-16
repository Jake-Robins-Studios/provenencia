# S20-D3 — The likeness viewer shows the whole photo, the likeness outlined

**Kind:** Claude Design board (**enhancement** of the likeness viewer: its image band shows the whole photo with an outline; its title row, step buttons, record row and footer are unchanged)
**Spike:** Provenencia Spike 20, Batch 12 — The whole picture in the gallery viewer
**View:** the likeness viewer (the panel a Person page's gallery tile opens)
**Implements later as:** PR **S20-31**
**Board:** agreed 2026-12-16. The [Person Detail board](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ) (only the user can open it), page "Person Detail - Gallery", two sections after the likeness viewer's S13 frames: "Likeness viewer — the whole photo, Regular beside Wide" (`lv-1a`, `lv-1b`) and "Likeness viewer — the band alone" (`lv-2a` pointer off, `lv-2b` pointer over, `lv-2c` keyboard focus, `lv-3` the neighbour from the same photo), with the VoiceOver note beside lv-2. The board draws what the brief asked; it adds that with Keyboard navigation off, focus draws neither the ring nor the outline, and that a loading photo leaves the band empty with the small spinner after a moment, as today
**Review:** with the plan, in [`../prs/S20-31-gallery-viewer-whole-photo.review.md`](../../prs/S20-31-gallery-viewer-whole-photo.review.md)
**Depends on:** —
**Related:** working rules "(Batch 12) Go decides whether a picture has a whole view", "(Batch 12) The outline is the user's 2026-12-03 call" and "(Batch 12) The viewer loads a source as the composer does" in [`../deployment-plan.md`](../../deployment-plan.md#batch-12--the-whole-picture-in-the-gallery-viewer); [the design](../../gallery-viewer-whole-image.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add the whole-photo frames beside the likeness viewer's existing frames. Keep the existing frame of the cropped likeness as the fallback state. Do not redraw the Person page, its gallery tiles or the viewer's title row, record row and footer.

## 1. Objective

A Person page lists its likenesses in a gallery of tiles. Clicking a tile opens the **likeness viewer**: a panel titled "Likeness of {person}" with the picture large in an image band, previous and next buttons beside it, a "2 / 7" counter, the picture's provenance record row under it, and **Use as portrait** in the footer. Today the band shows the cropped likeness, the small image cut from the photo, so a person cut from a group photo loses everyone around them.

This board shows the **whole photo** the likeness was cut from, fitted in the band, with an **outline** around the likeness: a plain box, as a photo app draws round a face. The outline shows while the pointer is over the photo; with macOS Keyboard navigation turned on, it also shows while the photo has keyboard focus. When there is no whole photo to show, the band shows the crop as it does today.

**What stays.** The tiles on the Person page (the crop). The panel's width at each width class, its title row, counter, step buttons, record row and footer. The band's height. Stepping with the arrow keys.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Likeness | A region a researcher drew on a Citation's page in the composer, saved with a crop (the tile's image) |
| Whole photo | The Artifact's own image file the region was drawn on. Only an image file has one in this board; a PDF page is a later board |
| The outline | The bounding box of the drawn region: the same box the crop was cut to, so the outline holds what the tile shows |
| No whole photo | A likeness whose region can no longer be read (its Citation's page was changed after drawing), a file that cannot be read or is too large, or a PDF: the band shows the crop |
| Fitted | The photo opens fitted to the band; there is no zoom and no pan |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Panel title | "Likeness of {person}" (as today) |
| VoiceOver label of the photo | "Likeness 2 of 7, from {citation line}" (as today) |
| VoiceOver value of the whole photo | "Whole photo, the likeness is outlined" |
| VoiceOver value when nothing can be shown | "Image unavailable" (as today) |

### 2.2 What this board is not

- A PDF page in the viewer (S20-D4, a later board).
- A zoom or pan, a toggle between the crop and the whole photo, a dimmed surround.
- The gallery tiles, the Event and Place galleries (their tiles open the Citation and have no viewer).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-31** | LV-1 – LV-6, LV-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| LV-1 | **The whole photo.** When the likeness has a whole photo, the band shows it fitted inside the band's middle column, centred, aspect kept, on the band's sunken surface. Draw a 3:2 group photo of five people. |
| LV-2 | **The outline on hover.** While the pointer is over the photo, a 2pt accent rectangle is drawn on the likeness's bounding box: no fill, no dimming, no handles, no label. It goes when the pointer leaves. Draw the band with the pointer over it and the outline round the second person from the left. |
| LV-3 | **The outline on keyboard focus.** With Keyboard navigation on, while the photo has keyboard focus the outline shows with the band's focus ring. Draw the band focused, outline and focus ring together. |
| LV-4 | **The crop when there is no whole photo.** The band shows the cropped likeness as today, with no outline on hover or focus. Keep the existing crop frame as this state; draw nothing new for it. |
| LV-5 | **Stepping.** Previous and next show the neighbouring likeness; a neighbour cut from the same group photo shows the same photo with its own box. While a photo loads the band is empty, with the small spinner after a moment, as today. Draw the next likeness from the same photo, outline on its box. |
| LV-6 | **VoiceOver.** The photo is one image element: label as today, value "Whole photo, the likeness is outlined" when the whole photo shows. No frame; list the copy in a small labelled note beside `lv-2`. |
| LV-W1 | **Wide.** The panel keeps its Wide width and its taller band (as today); the photo fits the taller band. Nothing else moves. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Likeness viewer | The panel at its Regular width over the Person page, band 440pt high | The panel at its Wide width, band 950pt high | Nothing: the photo fits the taller band; the panel is a sheet and keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): Person "Johann Weber"; Source "Weber family album"; Artifact ART-5RT8K "Family on the steps, 1898", a 6000 × 4000 photo of five people; likeness 2 of 5, the second person from the left, upper half of the photo; likeness 3 of 5, the middle person, from the same photo.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `lv-1a` | LV-1, LV-2 | Regular pane 1102 × 900: the viewer over the Person page, "2 / 5", the whole photo with the pointer over it and the outline |
| `lv-1b` | LV-W1 | Wide pane 2296 × 1440: the same |
| `lv-2` | LV-2, LV-3, LV-6 | The band alone, one small section: pointer off (no outline); pointer over (outline); keyboard focus (focus ring and outline). Beside it the VoiceOver note |
| `lv-3` | LV-5 | The band alone on "3 / 5": the same photo, the outline on the middle person |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The likeness viewer | Snowflake (Features/Conclusions) | Extend | `ConclusionPictureViewer` (`macos/App/Features/Conclusions/ConclusionPictureViewer.swift`) in a `PVPanel` | The same panel; only the band's content changes |
| Image band | Snowflake | Extend | `ConclusionPictureViewer.band` | Sunken surface, step columns and height as today |
| Whole photo | SwiftUI `Image` | Ship | `ConclusionPictureViewer.imageContent` | The same fitted image the crop uses, given the photo |
| Likeness outline | Snowflake | Extend | `ConclusionPictureViewer.imageContent` (an overlay on the image) | A 2pt `PVColor.accent` rectangle stroke over the image, the colour and width the composer's region outline uses (`ArtifactRegionOverlay`); drawn in the viewer, not a kit piece: one call site, and it has no handles or dimming, so it is not the composer's overlay either |
| Step buttons | Component | Ship | `PVIconButton` | As today |
| Fallback crop and its mark | Snowflake | Ship | `ConclusionPictureViewer.imageContent`, `CachedThumbnail` | As today |
| Spinner | Platform | Ship | `ProgressView` small | As today |

**Non-goals.** No new kit component. No zoom control, no toggle, no legend or caption naming the outline.

---

## 7. Handoff

When the board is agreed: record the frames and any change the board made on the **Board** line. S20-31's plan copies LV-1 – LV-6, LV-W1, the copy and the inventory, and moves from `Blocked — on board S20-D3` to `Planned`. When S20-31 lands, this brief moves to the spike's design archive. S20-D4 extends these frames for a PDF page.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
