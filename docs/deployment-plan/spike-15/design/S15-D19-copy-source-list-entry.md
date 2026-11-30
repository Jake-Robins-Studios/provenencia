# S15-D19 — Source page: Copy source-list entry

**Kind:** Claude Design board (**enhancement** of the Source page frames: one button in the Metadata section's header, its copied state and its failure toast. Extend those frames; nothing else on the page changes)
**Spike:** Provenencia Spike 15, slice 9
**View:** the Source page (its Metadata section)
**Implements later as:** PR **S15-23**
**Board:** — (not drawn yet). Draw it on the [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page* (Source Detail)
**Review:** with the plan, in [`../prs/S15-23-copy-source-list-entry.review.md`](../prs/S15-23-copy-source-list-entry.review.md)
**Depends on:** S15-16 (landed #914): the render request that renders a Source's list form; S15-21 (landed #930) and [S15-D9](archive/S15-D9-provenance-sheet-citations.md): the labelled copy button that writes rich text; S15-03 (landed #766) and [S15-D1](archive/S15-D1-source-page.md): the page layout. S15-D1's citation preview (SD-11 – SD-13) is not built (user, 2026-11-13); this board replaces it
**Related:** working rules "Boards flag needed fields; the engine decides the rows", "One render request for previews and the list entry" and "Citations render on demand, from SQL" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add one button to the Source page's Metadata section header, in the existing Regular and Wide frames. If the board has no current Source page frames, draw the page as § 2 describes it today, then add this brief's button. If the board still holds S15-D1's "Citation" section (frames 10a, 10b, 11), delete it: it is not built.

## 1. Objective

A Source type can have a **source-list entry** format: the line a bibliography prints for the Source: "Kansas. Ottawa County. 1880 U.S. census, population schedule." for a census, "Andreas, Alfred Theodore. *History of the State of Kansas*. Chicago: A. T. Andreas, 1883." for a book, its title in italics. The entry reads the Source alone, so it belongs to the Source page. This board adds one button that copies it, with its italics, so the researcher can paste it into a rich-text editor.

**What stays.** Everything else on the page: the header and its Copy… and Delete buttons, Description, Credibility, the Metadata board with its flags and marks, Evidence graphs, Artifacts, Notes, and the Regular and Wide arrangement. Full and short notes are copied where Citations are shown (the provenance sheet), not here.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The page | A pinned header (cover, title, the ref · type · date · Private row, Copy… and Delete icon buttons), then Description and Credibility, Metadata, Evidence graphs, Artifacts, Notes. Regular: one column, Description and Credibility beside Metadata. Wide: a main column (graphs, Artifacts, Notes) and a 480pt side column (Description, Credibility, Metadata) |
| Metadata header | A Section header "Metadata" with a help icon, and one trailing ghost button "Add field" (plus glyph) |
| The entry | Rendered by the engine from the type's list format and the Source's own values: title, date, the Source's metadata. Artifact, graph and Citation values never appear in it |
| No format | A type with no list format has no entry. Most seeded types have one; a researcher's own type may not |
| When it is built | When the button is clicked, from the Source as it is saved at that moment; nothing is shown or held before the click (user, 2026-11-30) |
| Missing fields | Not shown here. The Metadata board flags each field the entry needs (S15-D20) |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Button word | Source list |
| Tooltip and VoiceOver label | Copy source-list entry |
| VoiceOver announcement after a copy | Source-list entry copied |
| Failure toast (danger), title | Couldn't build the source-list entry |
| Failure toast, message | The engine's error message, as other failed actions show it |
| Empty toast (info), title | Nothing to copy: the source-list entry is empty. |

### 2.2 What this board is not

- S15-D1's citation preview: no rendered entry on the page, no full or short note, no "For" Citation picker, no Missing callout.
- Copying several Sources' entries at once (from the Sources list).
- A list-form button on the Source type page (its format editor already previews it).
- A new kit component.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-23** | SL-1 – SL-6, SL-W1 on the Source page | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| SL-1 | **The button.** The Metadata section header's actions hold a ghost button with the copy glyph and the word **Source list**, before **Add field**, the same size as Add field. Its tooltip and spoken label are **Copy source-list entry**. It is the kit's ClipboardButton in its labelled form, as the provenance sheet's Full and Short buttons are. Tab order: Source list, then Add field. |
| SL-2 | **Copied.** A click builds the entry, then copies the entry as rich text (italics kept) and as plain text. The glyph turns to a green check for 1.6 seconds, then back; VoiceOver hears "Source-list entry copied". The button is disabled for the moment the entry is being built; a second click during the check copies again. |
| SL-3 | **No format, no button.** The button is absent when the Source's type has no list format. Add field keeps its place at the right end of the header; nothing else moves. |
| SL-4 | **It follows the page.** Each click builds the entry afresh, so after any edit the next click copies the new entry. Changing the type to one with no list format removes the button; changing it to one with a format brings it back. |
| SL-5 | **Failure.** When the entry cannot be built, a danger toast says **Couldn't build the source-list entry** with the error's message; nothing is copied and the glyph does not turn to a check. The button stays. |
| SL-6 | **Empty.** When the format renders nothing for this Source, an info toast says **Nothing to copy: the source-list entry is empty.**; nothing is copied. |
| SL-W1 | **Wide.** The Metadata section sits in the 480pt side column, as today; the button rides in its header, unchanged. No other arrangement changes. Crossing 1600pt changes nothing. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Source page | One column; Metadata beside Description and Credibility; the button in Metadata's header | Main column and a 480pt side column; Metadata in the side column; the button in its header | Nothing new: the button moves with its section |

---

## 5. Suggested frames

**Data** (invent every record). A census Source "1880 U.S. census, Ottawa County, Kansas", type **Census**, values Jurisdiction "Kansas. Ottawa County", Creator "U.S." and Schedule "population schedule", dated 1880; its entry is "Kansas. Ottawa County. 1880 U.S. census, population schedule.". A book Source "History of the State of Kansas", type **Book**, Author sort "Andreas, Alfred Theodore", Place of publication "Chicago", Publisher "A. T. Andreas", dated 1883; its entry is "Andreas, Alfred Theodore. *History of the State of Kansas*. Chicago: A. T. Andreas, 1883." with the title in italics. A third Source "Letter from Mary Hale, 1902" of the researcher's type **Family letter**, which has no list format.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `d19-1a` | SL-1 | Regular pane 1102 × 900: the book Source; Metadata's header with Source list before Add field |
| `d19-1b` | SL-W1 | Wide pane 2296 × 1440: the same Source; Metadata in the side column with the button in its header |
| `d19-2` | SL-2 | The Metadata header alone: Source list in its copied state (green check) |
| `d19-3` | SL-3 | The Metadata header alone for the letter: Add field only |
| `d19-4` | SL-5, SL-6 | The failure toast and the empty toast alone, in the page's toast position |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Metadata section | Snowflake | Extend | `macos/App/Features/Sources/SourcePageMetadataView.swift` `SourcePageMetadataView` | Its header's actions gain the button before Add field |
| Section header | Component | Ship | `PVSectionHeader` | Unchanged; holds both actions |
| Copy button | Component | Extend | `PVClipboardButton` with `word:` | The labelled ghost form the provenance sheet uses, extended to build its text when clicked (disabled meanwhile). Not a local copy button, not an icon-only one |
| Add field | Component | Ship | `PVButton` (ghost, small) | Unchanged |
| Toast | Component | Ship | `PVToast` through `session.toasts` | The failure (danger) and the empty entry (info) |

**Non-goals.** No new kit component. No rendered entry on the page. No Callout for missing fields. No menu item.

---

## 7. Handoff

When the board is agreed: record the frames and any board decision (copy, placement) on the **Board** line here and in [`README.md`](README.md). S15-23's plan copies SL-1 – SL-6, SL-W1, the copy and the inventory, and moves from `Blocked — on board S15-D19` to `Planned`. When S15-23 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
