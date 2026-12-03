# S17-D9 — Conclusion page header: research label editor

**Kind:** Claude Design board (**enhancement** of the Conclusion page header: add the research label states and editor to the existing Person, Event and Place page frames)
**Spike:** Provenencia Spike 17, slice 6
**View:** the Conclusion page header (shared by the Person, Event, Place and later Organization pages)
**Implements later as:** PR **S17-14**
**Board:** — (not drawn yet)
**Review:** with the plan, in [`../prs/S17-14-working-label-editor.review.md`](../prs/S17-14-working-label-editor.review.md)
**Depends on:** S17-16 (landed #1080): the engine sends each title's source (name, label or ref)
**Related:** working rule "A working label is one audited write for every kind" in [`../deployment-plan.md`](../deployment-plan.md#working-labels); [`../working-labels.md`](../working-labels.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

## 1. Objective

Some Persons, Places, Events and households have no recorded name. The researcher still needs to call them something: "Mother of James", "the Smith homestead", "the Smith household". This board puts a **research label** editor in the header every Conclusion page shares, so the Person, Event and Place pages (and the Organization page when it comes) all get it from one place.

A research label is the researcher's own name for the thing. It is not evidence and no record gave it, so the page must never let it read as a recorded name. Lists and search already draw it in italic; the header does the same and says what it is.

**What stays.** The header's anatomy: thumbnail at the left, badge, title and the kind's line under the title, ref and member count at the right, the section switcher under it on the Person page. The title rule: recorded name, else research label, else ref. The page sections below the header. Nothing on this board is a new kit component.

This is an **enhancement** of the Conclusion page frames: add the label states to the existing header. Do not draw a second page.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Research label | Optional text on a Conclusion (a Person, Event, Place or Organization). One per Conclusion. Trimmed when saved; a blank label is no label. Not a Property value, has no Citation and is never shown as one |
| Title rule | A page is titled by its recorded name; with no name, by its research label in italic; with neither, by its ref (`PER-F4N2P`, mono). An Event with no recorded name is titled by its participants ("Birth of John Smith") ahead of its label, then by its label, then by its type and place ("Residence at 12 Mill Lane"), then its ref |
| Ref at the right | Shown at the header's right whenever the title is not the ref |
| Where a label shows today | Lists (Persons, Events, Places), the omnibar, Evidence graph card footers and Promote anchors, all in italic when the label titles the item |
| The edit | One field, one line of text, saved with Save or Return, dropped with Cancel or Escape. Saving an empty field removes the label. Saving refreshes the page, the lists and search |
| Unsaved edits | Leaving the page with an edited, unsaved label asks first, with the app's existing unsaved-work question, as the Source page's title does |
| Who sees it | Every Conclusion page, every kind, whatever titles the page (user, 2026-12-03) |

### 2.1 What this board is not

- The label field on Promote rows (S17-15, S17-D10).
- Choosing which label survives a merge (later, with handle merge).
- The Evidence graph card's label. The graph calls that a "working label"; this board never uses that word for the research label (user, 2026-12-03), and does not touch that field.
- A label history, a label per Source, or more than one label.
- A change to how lists, search or graph cards draw a label.
- The Organization page itself (S17-08). It gets this header when it lands.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-14** | WL-1 – WL-7, WL-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| WL-1 | **Titled by the label.** The display title is the label in italic. An edit control beside it (the Source page title's pencil, the kit's inline edit) opens the editor in place, at the title's size. Under the title, before the kind's own line, a quiet note says what the title is: "Research label — not a recorded name" (draft wording; the board fixes it) |
| WL-2 | **Titled by a name, with a label.** The title is the name, unchanged. A quiet line under the title and the kind's line reads the label in italic with its prefix ("Research label: Mother of James") and the edit control. It is clearly secondary to the name |
| WL-3 | **No label.** A Person titled by its ref, or a page titled by its name with no label, shows a ghost "Add research label" action in the WL-2 line's place. It opens the same editor |
| WL-4 | **Editor.** One line of text (at the title's size in WL-1's slot, the kit TextArea's display style as the Source title; an Input in the line) with placeholder "Research label", Save and Cancel, in the same slot as what it edits (WL-1: the title; WL-2 and WL-3: the line). It opens focused, on the saved label. Return saves, Escape cancels. A help line or the Field's hint says once: "Your own name, to find this again. It is not evidence and shows in italic." (draft wording; one string for every kind) |
| WL-5 | **Saving and errors.** While saving, the editor is disabled and Save spins. A failed save keeps the editor open with the error under it, as the Source title's does. No toast on success: the title or line changes in place |
| WL-6 | **Clearing.** Saving an empty field removes the label. On a page titled by the label, the title falls back to the ref (or, for an Event, to its type and place); the ref leaves the right column because it is now the title; WL-3's action appears |
| WL-7 | **Unsaved.** Leaving with an edited label raises the window's existing unsaved-work question, naming "the research label". No new dialog |
| WL-W1 | **Wide.** No arrangement change: the header keeps its band and its measure. The editor keeps the title's maximum width |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Conclusion page header (Person, Event, Place) | Header band over the page | The same band, the page's existing Wide columns below | Nothing: the label line and editor sit in the title column at both widths |

---

## 5. Suggested frames

**Data** (invent every record). Person **PER-K7M2Q** with no recorded name, label **Mother of James**, 3 records; Person **John Smith** (name recorded) with label **Johnny of Mill Lane**; Person **PER-R3T8W** with no name and no label; Place **PLA-H2N6D** with no toponym, label **the Smith homestead**; Event **Birth of John Smith** (participant title) with label **John's birth (family Bible)**.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `wl-1a` | WL-1 | Person page, Regular pane 1102 × 900, light: Mother of James, italic title, note, edit control, ref at the right |
| `wl-1b` | WL-W1 | `wl-1a` at Wide pane 2296 × 1440 |
| `wl-2` | WL-2 | Person page header, Regular: John Smith with the label line |
| `wl-3` | WL-3 | Header crops: PER-R3T8W titled by its ref with "Add research label"; John Smith with no label and the action |
| `wl-4` | WL-4, WL-5 | **Editor states**, header crops: editing the title (WL-1), editing the line (WL-2), saving, a save error |
| `wl-5` | WL-1, WL-2 | Place page header for the Smith homestead (WL-1) and Event page header for Birth of John Smith (WL-2), light and dark |
| `wl-6` | WL-6 | Before and after clearing Mother of James: the title becomes PER-K7M2Q and the action appears |
| `wl-7` | WL-7 | The existing unsaved-work question naming the research label, over `wl-1a` |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Conclusion page header | Snowflake | Extend | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailHeader` | The one header every kind shares; gains the label line and editor. No per-kind header |
| Title text | Component | Ship | `macos/App/DesignSystem/Components/TitleText/PVTitleText.swift` | Already draws a label in italic and a ref in mono |
| Display ↔ editor with Save and Cancel | Component | Ship | `macos/App/DesignSystem/Components/InlineEdit/PVInlineEdit.swift` | The edit control, editor slot and Save / Cancel, as the Source page title uses it (horizontal) |
| Edit draft | Component | Ship | `PVInlineDraft.swift` | Holds the typed label; its unsaved entry feeds WL-7 |
| Title-size field | Component | Ship | TextArea (`PVTextArea`, display typography, one line) | The editor in the title slot (WL-1), as the Source page title edits; Return saves |
| Single-line field | Component | Ship | Input (`PVInput`) | The editor in the label line (WL-2, WL-3) |
| "Add research label" | Component | Ship | Button, ghost, small | Not a new link style |
| Note under the title | Snowflake | Extend | in `ConclusionDetailHeader` | Part of the header: caption text in the muted ink; not a Callout, a Badge or a new component |
| Unsaved question | Component | Ship | `PVUnsavedWork` (Confirm) | The window's existing question; no new dialog |
| Error under the editor | Component | Ship | ErrorText via `PVInlineEdit`'s `error` | As the Source title |

**Non-goals.** No new kit component. No label chip or badge. No toast on save. No per-kind header. No change to lists, search or graph cards.

---

## 7. Handoff

When the board is agreed: record the date and the artifact link on the **Board** line here, in [`README.md`](README.md), and on S17-14's plan, with the final copy for WL-1, WL-2, WL-3 and WL-4 written into § 4 here. S17-14's plan moves from `Blocked — on board S17-D9` to `Planned`. When S17-14 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
