# S17-D9 — Conclusion page header: research label editor

**Kind:** Claude Design board (**enhancement** of the Conclusion page header: add the research label slot and dialog to the existing Person, Event and Place page frames)
**Spike:** Provenencia Spike 17, slice 6
**View:** the Conclusion page header (shared by the Person, Event, Place and later Organization pages)
**Implements later as:** PR **S17-14**
**Board:** agreed 2026-12-03; landed in S17-14 [#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122) — [Person](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), [Event](https://claude.ai/artifact/5ciAxv86fYtrUvuCHPuuJ5), [Place](https://claude.ai/artifact/WTfDyrGRH2PEtXyhY2KJtt)
**Review:** with the plan, in [`../prs/S17-14-working-label-editor.review.md`](../../prs/S17-14-working-label-editor.review.md)
**Depends on:** S17-16 (landed #1080): the engine sends each title's source (name, label or ref)
**Related:** working rule "A working label is one audited write for every kind" in [`../deployment-plan.md`](../../deployment-plan.md#working-labels); [`../working-labels.md`](../../working-labels.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

## 1. Objective

Some Persons, Places, Events and households have no recorded name. The researcher still needs to call them something: "Mother of James", "the Smith homestead", "the Smith household". This board puts a **research label** in the header every Conclusion page shares, so the Person, Event and Place pages (and the Organization page when it comes) all get it from one place.

A research label is the researcher's own name for the thing. It is not evidence and no record gave it, so the page must never let it read as a recorded name. Lists and search already draw it in italic; the header's title does the same.

**One rule on every kind.** The left of the header is the Conclusion: badge, title, the kind's line. The right column is metadata: the research label slot, then the ref, then the member count. Adding and editing both open the kit's FormDialog; the header has no inline form, no tooltip and no reserved space.

**What stays.** The header's anatomy: thumbnail at the left, badge, title and the kind's line under the title, member count at the right, the section switcher under it on the Person page. The title rule: recorded name, else research label, else ref. The page sections below the header. Nothing on this board is a new kit component.

This is an **enhancement** of the Conclusion page frames: add the label states to the existing header. Do not draw a second page.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Research label | Optional text on a Conclusion (a Person, Event, Place or Organization). One per Conclusion. Trimmed when saved; a blank label is no label. Not a Property value, has no Citation and is never shown as one |
| Title rule | A page is titled by its recorded name; with no name, by its research label in italic; with neither, by its ref (`PER-F4N2P`, mono). An Event with no recorded name is titled by its participants ("Birth of John Smith") ahead of its label, then by its label, then by its type and place ("Residence at 12 Mill Lane"), then its ref |
| Ref at the right | Always shown at the header's right, whatever titles the page, so a ref-titled page shows it twice (user, 2026-12-03) |
| Where a label shows today | Lists (Persons, Events, Places), the omnibar, Evidence graph card footers and Promote anchors, all in italic when the label titles the item |
| The edit | A FormDialog with one field, one line of text, saved with Save or Return, dropped with Cancel or Escape. Saving an empty field removes the label. Saving refreshes the page, the lists and search |
| Unsaved edits | Cancelling the dialog with an edited label asks first, with the kit's existing dirty-sheet question |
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
| **S17-14** | WL-1 – WL-8, WL-W1 | Anything in § 2.1 |

---

## 4. Requirements

Final copy is the agreed board's (2026-12-03).

| ID | Requirement |
| --- | --- |
| WL-1 | **Titled by the label.** The display title is the label in italic. The right column's slot shows the caption "Research label", then the label with a pencil IconButton ("Edit research label"), then the ref and the member count |
| WL-2 | **Titled by a name, with a label.** The title is the name, unchanged. The slot is the same as WL-1's: caption, label, pencil |
| WL-3 | **No label.** A page titled by its ref or by a name, with no label: the slot shows the caption and a ghost Button "Add research label" |
| WL-4 | **Dialog.** The pencil and the Add button open the same FormDialog (480 wide). Title "Add research label" with no label, "Edit research label" with one. Subtitle, per kind: "A custom label to help identify persons whose researched name is unknown or non-existent." (events, places; organizations when S17-08 lands). One Field "Research label" over an Input, placeholder "e.g., Mother of John Smith, The Smith Homestead, Smith Family Immigration from England". It opens focused, on the saved label. Save and Cancel; Return saves, Escape cancels |
| WL-5 | **Saving and errors.** While saving, Save spins and the form is disabled. A failed save keeps the dialog open with a danger Callout: "The research label could not be saved. Try again." No toast on success: the title and slot change in place |
| WL-6 | **Clearing.** Saving an empty field removes the label. On a page titled by the label, the title falls back to the ref (or, for an Event, to its type and place); the slot shows WL-3's Add button |
| WL-7 | **Unsaved.** Cancelling (Escape, a click outside) with an edited label asks the kit's existing dirty-sheet question. No new dialog |
| WL-8 | **Ref always shown.** The ref sits in the right column on every page, including a page titled by its ref |
| WL-W1 | **Wide.** No arrangement change: the header keeps its band and its measure; the slot stays in the right column |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Conclusion page header (Person, Event, Place) | Header band over the page | The same band, the page's existing Wide columns below | Nothing: the slot sits in the right column at both widths; the dialog is a sheet |

---

## 5. Frames

Agreed frames, by board. **Person:** `wl-1a` (titled by the label, Regular), `wl-1b` (Wide), `wl-2` (name with a label), `wl-3a` (titled by its ref, no label), `wl-3b` (name, no label), `wl-4a` (edit dialog from the pencil), `wl-4b` (add dialog), `wl-5a` (saving), `wl-5b` (save error), `wl-6b` (after saving an empty field), `wl-7` (cancelling with an unsaved label). **Event:** `wl-2a`, `wl-5a` (dark), `wl-1`, `wl-3`, `wl-4`. **Place:** `wl-1a`, `wl-1b`, `wl-5a` (dark), `wl-2`, `wl-3`, `wl-4a`, `wl-5b`.

`wl-7` on the Person board draws its own question ("Discard the research label edit?"); the build uses the kit's dirty-sheet question instead, as WL-7 says.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Conclusion page header | Snowflake | Extend | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailHeader` | The one header every kind shares; its right column gains the slot and always draws the ref. No per-kind header |
| Title text | Component | Ship | `macos/App/DesignSystem/Components/TitleText/PVTitleText.swift` | Already draws a label in italic and a ref in mono |
| Pencil | Component | Ship | IconButton (`PVIconButton`) | Opens the Edit dialog |
| "Add research label" | Component | Ship | Button, ghost, small | Opens the Add dialog; not a new link style |
| Dialog | Component | Ship | FormDialog (`pvFormDialog(item:)`) | Title, subtitle, Save, Cancel, running and dirty states |
| Field and input | Component | Ship | Field + Input (`PVField`, `PVInput`) | One line |
| Save error | Component | Ship | Callout, danger | At the top of the form, as the Source date dialog |
| Unsaved question | Component | Ship | The sheet's dirty question (Confirm) | The kit's own; no new dialog |

**Non-goals.** No new kit component. No inline editor in the header. No label chip or badge. No toast on save. No per-kind header. No change to lists, search or graph cards.

---

## 7. Handoff

Agreed 2026-12-03: the Board line here, [`README.md`](../README.md) and S17-14's plan record the three boards. S17-14's plan is `Planned`. When S17-14 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
