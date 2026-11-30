# S15-D25 — Metadata page: a field's unknown text

**Kind:** Claude Design board (**enhancement** of the Metadata page's detail pane: the add form, the edit form and a plugin field's read-only detail. Extend those frames; the list is unchanged)
**Spike:** Provenencia Spike 15, slice 9
**View:** the Metadata page (the field list and its 380pt detail pane)
**Implements later as:** PR **S15-46**
**Board:** agreed 2026-11-30 (user). [Metadata](https://claude.ai/artifact/PN85bP5Lhy2RZVQgUa8Gug): page *Source Fields Pane* (the board's entry page; its component *Metadata page* draws the pane), frames `ut-1a` (Regular), `ut-1b` (Wide), `ut-2`, `ut-3`, `ut-4`. The board follows the brief: no change to copy or placement
**Review:** with the plan, in [`../prs/S15-46-field-unknown-text.review.md`](../../prs/S15-46-field-unknown-text.review.md)
**Depends on:** S15-37 (landed #879): `source_metadata_fields.unknown_text` and its update write; S15-41 (landed #1045) and [S15-D22](archive/S15-D22-value-mark-control.md): the Unknown mark on a board row, whose printed text this field sets
**Related:** working rule "A value can be marked unknown or supplied" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [`evidence-explained-citation-map.md` § 6.10](../../evidence-explained-citation-map.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide); [wide-layout idea](../../../../ideas/wide-layout.md) (Properties, Metadata row)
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

This brief is an **enhancement**: add one field to the Metadata page's existing detail pane frames. If the board has no Metadata page frames yet, draw the page as § 2 describes it today, then add this brief's field.

## 1. Objective

A metadata value can be marked **Unknown** on any board (S15-D22). A citation then prints the field's **unknown text** in the value's place: "n.p." for Publisher and Place of publication, "unpaginated" for Page. Today nothing in the app shows or edits that text. This board adds it to the field's form on the Metadata page, so a researcher can change a seeded text ("n.p." → "s.n.") or give their own field one ("not stated").

**What stays.** The list, its columns, sort and count line. The detail pane's width (380pt), header, key preview, data type, Description, Delete and the DeleteImpact confirm. Save and Revert, and the "Field added" and "Field updated" toasts. A plugin field stays read-only.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The page | A list page: header (title "Metadata", description, count line, Add field button), then the field list beside a 380pt detail pane on the right. The pane shows an empty state, the add form, a field's edit form, or a plugin field's read-only detail |
| The form | Header (eyebrow "Field" or "New field", the label as title, an origin pill, the mono key with its hint, a Delete icon button on a saved field), a divider, then Label (required), Data type (a select on add, read-only text on edit), Description, and the action row: Add field / Save changes and Cancel / Revert |
| Unknown text | One short line per field, any wording, often an abbreviation ("n.p.", "unpaginated", "n.d."). Empty means a value marked unknown prints nothing in the citation, though it still answers the field |
| Who edits it | Every field the project owns, the seeded (Provenencia) ones and the researcher's own, the same way. A plugin's field is read-only, unknown text included |
| Where it shows | Nowhere else on this page. It is printed in citations and in a marked value's reading on the boards |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Field label | Unknown text |
| Hint under the input | What a citation prints when a value is marked unknown, like n.p. Empty prints nothing. |
| Placeholder (add form only) | not stated |
| Plugin detail: section label | Unknown text |

### 2.2 What this board is not

- A column for the unknown text in the field list.
- A citation preview beside the field.
- Changing how a marked value reads on the boards (S15-D22).
- A new Wide arrangement of the list (§ 4.1).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S15-46** | UT-1 – UT-5, UT-W1 on the Metadata page's detail pane | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| UT-1 | **The field.** On the add form and the edit form, an **Unknown text** field (single-line Input in a Field, with § 2.1's hint) sits below Description and above the action row. Tab goes Label → Description → Unknown text → the buttons (Data type sits between Label and Description on the add form, as today). |
| UT-2 | **Add.** The add form's field is empty with the placeholder "not stated". **Add field** creates the field with the text typed there; an empty field creates it with none. |
| UT-3 | **Edit opens on the saved text.** Publisher shows "n.p.", Page "unpaginated", a field with none an empty input with no placeholder (as Description on edit). |
| UT-4 | **Save and Revert follow it.** Changing only the unknown text enables Save changes and Revert. Revert puts back the saved text. Saving an emptied field stores none. Leading and trailing spaces are not kept. The "Field updated" toast is unchanged. |
| UT-5 | **A plugin field.** The read-only detail gains an **Unknown text** section below Description: the text in secondary ink, or an em dash when there is none, drawn as the Description section is. |
| UT-W1 | **Wide.** The arrangement is today's: the list takes the extra width and the detail pane stays 380pt on the right, so the form keeps its measure (this brief decides that the list, not the pane, takes the width). Typed text survives a resize across 1600pt. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Metadata page | List beside the 380pt detail pane | The same; the list is wider, the pane stays 380pt | Nothing: the new field is inside the pane |

---

## 5. Suggested frames

**Data** (invent every record). Seeded fields **Publisher** (unknown text "n.p."), **Page** ("unpaginated"), **Author** (none); the researcher's field **Census district** (none); the plugin field **Memorial id** from the plugin `findagrave` (none).

| Frame | Requirement | Draw |
| --- | --- | --- |
| `ut-1a` | UT-1, UT-3 | Regular pane 1102 × 900: Publisher selected, the edit form with Unknown text "n.p.", Save and Revert disabled |
| `ut-1b` | UT-W1 | Wide pane 2296 × 1440: the same state; the list wide, the pane 380pt |
| `ut-2` | UT-4 | The edit form after "n.p." is changed to "s.n.": Save changes and Revert enabled |
| `ut-3` | UT-2 | The add form: label "Census district" typed, Unknown text empty with its placeholder |
| `ut-4` | UT-5 | Memorial id selected: the plugin callout, Data type, Description, Unknown text "—" |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Detail pane | Snowflake | Extend | `macos/App/Features/Metadata/MetadataDetailPane.swift` `MetadataDetailPane` | The form and the read-only detail each gain one row |
| Field + Input | Component | Ship | `PVField`, `PVInput` | The Unknown text input with its hint, as Description is drawn. Not a TextArea: one short line |
| Read-only section | Snowflake (the shared vocabulary shell, `Features/CatalogVocabulary/`) | Extend | `macos/App/Features/CatalogVocabulary/VocabularyChrome.swift` `VocabularyLabeledSection` | The plugin field's Unknown text and its Description: one label-and-text section, an em dash when empty. Not a local copy per section |
| Action row | Snowflake (the shared vocabulary shell) | Ship | `VocabularyFormActions` | Unchanged; its enabled state follows UT-4 |
| Toast | Component | Ship | `PVToast` through `session.toasts` | Unchanged "Field added" and "Field updated" |

**Non-goals.** No new kit component. No list column. No preview. No Badge or icon for the unknown text.

---

## 7. Handoff

When the board is agreed: record the frames and any board decision (copy, placement) on the **Board** line here and in [`README.md`](../README.md). S15-46's plan copies UT-1 – UT-5, UT-W1, the copy and the inventory, and moves from `Blocked — on board S15-D25` to `Planned`. When S15-46 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
