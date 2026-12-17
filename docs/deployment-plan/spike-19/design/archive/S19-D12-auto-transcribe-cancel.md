# S19-D12 — Auto Transcribe running: Cancel beside it

**Kind:** Claude Design board (**enhancement** of the Evidence graph board's Citation composer page: Auto Transcribe's running state gains a Cancel button; the 30-second limit's message)
**Spike:** Provenencia Spike 19, Slice 4 — The Citation editor
**View:** the Citation composer, a page of the Evidence graph (one page): the Citation panel's Transcription field
**Implements later as:** PR **S19-29**
**Board:** agreed 2026-12-17. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Citation composer", frames `at-1` (running, Cancel beside Auto transcribe), `at-2a` (after Cancel) and `at-2b` (after 30 seconds), after S19-D9's `ce-6`. No Wide frame (AT-W1). The board drew what this brief asks; where they differ, the board wins
**Review:** with the plan, in [`../prs/S19-29-auto-transcribe-cancel.review.md`](../../prs/S19-29-auto-transcribe-cancel.review.md)
**Depends on:** S19-D9 (agreed 2026-12-17): the Citation panel beside the Metadata panel, frames `ce-1a` to `ce-6`
**Related:** working rule "Auto Transcribe holds every leave while it runs, and can be stopped" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [design](../../composer-in-graph.md#leaving-unsaved-work-and-auto-transcribe); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**. Work on the Citation composer page's S19-D9 frames (`ce-1b`, the Citation panel open at Regular). Do not redraw the page: only the Transcription field's header changes, and one state is added. The Metadata panel, the viewer and the rest of the Citation panel stay as drawn.

## 1. Objective

**Auto Transcribe** (the button reads "Auto transcribe") reads an image Artifact's text on the Mac (Apple's Vision) and fills the Citation's transcription. On a large page it can take a long time, and today nothing can stop it: the button spins, and the pickers, the region tools, Delete and Save citation are off until it ends. While it runs, Back, Return to graph, switching Citation and the sidebar wait for it.

This board adds the way out:

- A **Cancel** button beside the running Auto Transcribe button stops it. The reading writes nothing, and nothing else is shown. If the researcher had pressed Back while it ran, Cancel drops that Back too: the composer stays (user, 2026-12-17).
- After **30 seconds** it stops on its own and shows today's failure callout under the transcription: "Provenencia couldn’t read this image. The transcription is unchanged."

**What stays.** The Auto Transcribe button, its spinner while it runs and its place at the top right of the Transcription field; Paste from selection on a PDF; the replace and whole-page confirms before it starts; the "Nothing was found" and failure callouts; which controls are off while it runs.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Auto Transcribe | Only on an image Artifact with its file. Reads the whole image, or the Citation's drawn region. The result replaces the transcription (a confirm asks first when text is there) |
| Running | The Auto Transcribe button shows its spinner and is off. Off as well: the Artifact and Citation pickers, the region tools, Paste, Delete and Save citation. The transcription text stays editable |
| A leave while it runs | Back, Return to graph, switching Citation, the sidebar and Quit wait with nothing on screen, and happen once it ends |
| Cancel | Stops the reading, which writes nothing: the transcription keeps what it holds. No callout. VoiceOver hears "Auto transcribe stopped." A leave that was waiting is dropped: the composer stays |
| The 30-second limit | It stops on its own and shows the failure callout. A leave that was waiting then happens |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Cancel button (label) | Cancel |
| Cancel button (help and VoiceOver) | Stop Auto transcribe |
| VoiceOver, after Cancel | Auto transcribe stopped. |
| Callout after 30 seconds (today's words) | Provenencia couldn’t read this image. The transcription is unchanged. |

### 2.2 What this board is not

- A progress bar, a countdown or a time estimate.
- A faster or a remote transcriber.
- Cancel for Paste from selection: it is instant.
- The Citation panel's or the Metadata panel's layout (S19-D9).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-29** | AT-1 – AT-4, AT-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| AT-1 | **Cancel beside the running button.** While Auto Transcribe runs, a Cancel button (Button, secondary, small, no icon) sits immediately left of the Auto Transcribe button in the Transcription field's header, on the same line and the same baseline. The Auto Transcribe button keeps its spinner. Cancel's help and VoiceOver label read "Stop Auto transcribe". When it is not running, Cancel is not there and nothing moves. |
| AT-2 | **After Cancel.** The reading writes nothing: the transcription keeps what it holds, Auto Transcribe is on again, no callout. |
| AT-3 | **After 30 seconds.** The field shows today's warning Callout under the transcription ("Provenencia couldn’t read this image. The transcription is unchanged."), with Auto Transcribe on again. |
| AT-4 | **Fits the Citation panel.** The field's header holds the label "Transcription", Cancel and the running Auto Transcribe button on one line in the Citation panel's width (S19-D9) without cutting the label. |
| AT-W1 | **Wide.** Nothing moves: the Citation panel keeps its width at Wide (S19-D9 CE-W1), so the field is the same at both widths. Draw it once. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Citation composer, Transcription field | The field in the Citation panel, Cancel beside the running Auto Transcribe | The same: the Citation panel keeps its width | Nothing |

---

## 5. Suggested frames

**Data** (as S19-D9; invent every record): Artifact "Parish register, page 13" (a JPEG, 2400 × 3200) with CIT-9RW3T "Burial of Ann Hale"; its transcription empty before the run.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `at-1` | AT-1, AT-4 | Regular pane 1102 × 900 (as `ce-1b`): CIT-9RW3T open on the JPEG, Auto Transcribe running with its spinner, Cancel beside it, the pickers and Save citation off |
| `at-2` | AT-2, AT-3 | The Transcription field alone, two variants labelled "After Cancel" (as before the run) and "After 30 seconds" (the failure callout) |

No Wide frame: AT-W1 says nothing moves, and `ce-1c` already shows the Citation panel at Wide.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Auto Transcribe button | Component | Ship | `PVButton` primary, small, `loading:` (`CitationComposerEvidenceColumn.readingAction`) | Unchanged; its spinner is the running state |
| Cancel | Component | Ship (new call site) | `PVButton` secondary, small, no icon, in `readingAction` | Not an IconButton, not a new Stop control |
| Failure callout | Component | Ship | `PVCallout` warning (`transcriptionOCRMessage`) | Today's words |
| Transcription field | Component | Ship | `PVField` + `PVTextArea` | Unchanged |

**Non-goals.** No new kit component. No progress control. No change to the Metadata panel, the viewer, the cards or the Citations control.

---

## 7. Handoff

When the board is agreed: record the frames on the **Board** line. S19-29's plan copies AT-1 – AT-4, AT-W1 and the inventory, and moves from `Blocked — on board S19-D12` to `Planned` once S19-17 has landed. When S19-29 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
