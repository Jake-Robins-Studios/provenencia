# S18-D3 — Source page: a read that failed

**Kind:** Claude Design board (**enhancement** of the Source page frames: two failure states of the page. Extend those frames; the page's sections are unchanged)
**Spike:** Provenencia Spike 18, Batch 2 — Source page cache writes
**View:** the Source page
**Implements later as:** PR **S18-08**
**Board:** agreed 2026-12-02 (user). [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page* (Source Detail), section *Read failed*: frames `rf-1a`, `rf-1b`, `rf-2`, `rf-3a`, `rf-3b`, `rf-4`. Board decision: RF-3's callout sits at the top of the page below the header line, scrolling with the page, not pinned in the header; at Wide it spans the page group (main and side columns); the requirements below say so. Copy as § 2.1
**Review:** with the plan, in [`../prs/S18-08-source-page-read-failure.review.md`](../../prs/S18-08-source-page-read-failure.review.md)
**Depends on:** S18-06 (landed #1089): the page reads its cached value; S18-07 (landed #1077): a reload that fails behind a value stays owed; S18-34 (landed #1087): a danger callout speaks by default
**Related:** working rule "(Batch 2) A page leaves only when its entity is gone" in [`../deployment-plan.md`](../../deployment-plan.md#batch-2--source-page-cache-writes); audit M9 in [`../app-audit.md`](../../app-audit.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add two failure states to the Source page's existing frames. Its sections, header, menus and dialogs are unchanged.

## 1. Objective

Today any failed read of a Source page sends the researcher back to the Sources list with no word of why, even when the Source is there and the failure would pass on a second try (audit M9). And when a reload fails while the page is already on screen, the page keeps showing its old rows and says nothing. This board draws both failures on the page itself: the error, and a Try again that reads the page again.

**What stays.** A Source that no longer exists still leaves for the Sources list with its toast ("This Source no longer exists.", or "“Family album” was deleted." when a write found it gone). The page's own write-failure banner above the sections, its loading spinner, every section, the header and its menu.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The page | A record page on Page columns: a pinned header (cover thumbnail, title, the meta row with ref, type, date and Private, the page menu), then Description and Credibility beside Metadata, then Evidence graphs, Artifacts and Notes. At Wide, Description, Credibility and Metadata move to a 480pt side column beside the rest |
| First read | The page reads one value for the whole page. Until it arrives the header is empty and a spinner shows. If it fails, nothing about the Source is known: no title, no type, no sections |
| Reload behind the page | A page on screen reloads when something it shows changes elsewhere (an Artifact added from another place, a field relabelled), and a page visited earlier reloads when shown again. A reload that fails leaves the old rows on screen, still editable |
| Gone | The engine answers "not found" for a Source that was deleted. Only then does the page leave |
| Write failure | A failed save on the page already shows a danger callout above the sections (the page banner). It is about one write, not the read, and is unchanged |
| Try again | Reads the page again. While it reads, its button shows a spinner and the callout stays. On success the callout goes and the page draws. On failure the callout stays, speaks again, and the keyboard stays on Try again |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Callout title (both states) | This Source could not be read |
| First read: message | The error's own sentence, e.g. "The project could not be read. Close other apps that use it and try again." |
| Reload behind the page: message | The error's own sentence, then "What is shown is from the last time it was read." |
| Button (both states) | Try again |

### 2.2 What this board is not

- A new look for the "no longer exists" leave, or its toast.
- A failure state for any one section (Evidence graphs, Artifact graph links): they keep their own.
- A change to the write-failure banner.
- The Sources list, the Metadata page, or any other page.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S18-08** | RF-1 – RF-5, RF-W1 on the Source page | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| RF-1 | **First read failed.** The page stays. The pinned header band is empty, as it is while loading: nothing is known to name. In the sections' place, one danger Callout with § 2.1's title, the error's message, and a small secondary **Try again** button in the callout. Nothing else draws: no sections, no empty states. |
| RF-2 | **Try again on the first read.** While it reads, Try again shows its spinner and the callout stays where it is. On success the callout goes and the page draws as usual, header included. |
| RF-3 | **Reload failed behind the page.** The page keeps its rows. One danger Callout with § 2.1's title, the stale message and **Try again** sits at the top of the page, below the header line, above the sections; it scrolls with the page. The sections stay editable. |
| RF-4 | **Try again behind the page.** While it reads, Try again shows its spinner and the rows stay. On success the callout goes. |
| RF-5 | **With the write banner.** A failed write while RF-3's callout shows: the read callout first, then the write banner below it, both at the top of the page; neither replaces the other. |
| RF-W1 | **Wide.** RF-1: the callout keeps the Regular page band (1180pt at most), centered in the pane; there is no side column, since nothing is known to put in it. RF-3: the callout spans the page group, main and side columns, above both; the columns below are as today. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page, first read failed | Empty header band; the callout at the top of the page band | The same callout, centered at the page band's width | Nothing: one callout, centered |
| Source page, reload failed | The callout at the top of the page; the sections below as today | The callout across the page group; Description, Credibility and Metadata in the side column below it, as today | Nothing new: the sections move as they do today |

---

## 5. Suggested frames

**Data** (invent every record). The Source **Family album** (SRC-7K2QM, type Photograph album, dated 1880–1912), with two Artifacts, one Evidence graph and one note; the error sentence of § 2.1.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `rf-1a` | RF-1 | Regular pane 1102 × 900: empty header band, the first-read callout |
| `rf-1b` | RF-W1 | Wide pane 2296 × 1440: the same, centered |
| `rf-2` | RF-2, RF-4 | The callout alone: Try again with its spinner (one small section, not a whole page) |
| `rf-3a` | RF-3 | Regular pane: Family album drawn as today, the stale callout at the top of the page |
| `rf-3b` | RF-W1 | Wide pane: the same, with the side column |
| `rf-4` | RF-5 | Regular pane: the stale callout, then the write banner, at the top of the page |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Retry callout | Component | Ship | `macos/App/DesignSystem/Components/Callout/PVRetryCallout.swift` `PVRetryCallout`, built by `PVRetryCallout.readNotice` (`macos/App/Features/Workspace/Session/QueryHandle+RetryCallout.swift`, S18-08) | Both states, as the record pages draw theirs. A danger Callout with one small secondary Try again; speaks on each new failure. Not a Callout plus a local Button |
| Page columns | Component | Ship | `PVPageColumns` | The pinned header band and the page band; RF-1's callout keeps the page band (`pvKeepsPageBand()`) |
| Source page header | Snowflake | Ship | `macos/App/Features/Sources/SourcePageIdentityHeader.swift` `SourcePageIdentityHeader` | Draws nothing until the page is read (RF-1); unchanged |
| Source page shell | Snowflake | Extend | `macos/App/Features/Sources/SourcePageView.swift` `SourcePageContent` | Chooses spinner, RF-1's callout, or the sections |
| Write banner | Component | Ship | `PVCallout` (danger) in `SourcePageOverview` | Unchanged (RF-5) |
| Gone toast | Component | Ship | `PVToast` through `session.toasts` | Unchanged; not drawn on this board |

**Non-goals.** No new kit component. No EmptyState for a failed read: a failure is a Callout. No illustration, no icon beyond the Callout's own. No title in the header from another source (the Sources list's row) when the read failed.

---

## 7. Handoff

When the board is agreed: record the frames and any board decision (copy, placement) on the **Board** line here and in [`README.md`](../README.md). S18-08's plan copies RF-1 – RF-5, RF-W1, the copy and the inventory, and moves from `Blocked — on board S18-D3` to `Planned`. When S18-08 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
