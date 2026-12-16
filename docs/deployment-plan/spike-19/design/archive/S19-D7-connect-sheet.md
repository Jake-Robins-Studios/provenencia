# S19-D7 — The Connect sheet

**Kind:** Claude Design board (**enhancement** of the Evidence graph board: add the Connect sheet over the graph, the graph after a connection saves, the no-Citation refusal, and Edit on the connection sentence's menu; the S19-D3 card frames, the connection card included, are unchanged)
**Spike:** Provenencia Spike 19, Slice 3 — Entry on the cards
**View:** the Evidence graph (a sheet over it, its toasts, and the connection sentence's menu)
**Implements later as:** PR **S19-15**
**Board:** agreed 2026-12-16. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, file `Sheets`, section "Connect", frames `cn-1a` – `cn-5`. Its decisions: the sheet is 440 pt at both widths; New term… sits under a hairline with a plus mark in the gutter; the New term field sits under the term field; while it shows, the subtitle reads the typed word; the Citation line is the field's muted help text
**Review:** with the plan, in [`../prs/S19-15-connect-onto-citation.review.md`](../../prs/S19-15-connect-onto-citation.review.md)
**Depends on:** S19-D3 (agreed 2026-12-10): the connection card redrawn in frame `cd-12` (CD-23, CD-24), which S19-15 also ships; S19-14 (landed #1275): the connection sentence's right-click menu and the Move sheet (S19-D6, frames `mv-1` – `mv-4`), whose sheet this one sits beside; S19-08 (landed #1238): the card's term list ending in New term…
**Related:** working rules "Connect stays arm-and-click and writes onto the selected Citation", "A row's context menu holds Edit, Delete and Move to Citation…" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [feature §5](../../evidence-entry-on-cards.md#5-connections); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: draw the Connect sheet over the graph, the graph after a connection saves, the refusal toast, and Edit on the sentence's menu. Do not redraw the cards (the connection card is `cd-12`), the canvas, the add-card toolbar, the Citations control or the Move sheet. The sheet sits beside the Move sheet (`mv-2a`) in the file `Sheets` and shares its language.

## 1. Objective

A researcher connects two cards without leaving the graph. They arm **Connect** in the add-card toolbar, click John Hale, then click the Baptism of Thomas Hale: the connection is written onto the Citation selected in the Citations control. When the connection's type needs a word more (John's **role** at the baptism, the **relationship type** between two people), a small **Connect sheet** asks for it first; when it needs nothing (an Event at a Place), the connection saves at once with no sheet. Either way the new connection card appears halfway between the two, selected, Connect disarms, and a toast says what was saved (user, 2026-12-12).

The same sheet changes a saved connection's role: right-click a connection card's sentence and choose **Edit** (user, 2026-12-12). The card's own Edit button and its description sheet are gone (S19-D3 CD-23), so this is the one way to change the role.

**What stays.** Arm-and-click: arm Connect, click one card, click the other; Escape disarms. The refusal of a pair no rule connects (a Person to a Place): today's danger toast, unchanged. The connection card as `cd-12` draws it.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Connection | A small card between two Subject cards, written as two or three Observations on one Citation: one for each end, and one for its term when the type has one. Its sentence reads them, in the words the card uses today ("John Hale participated as father at Baptism of Thomas Hale") |
| Connection types and their term | Person–Event: participation, term **Role** (Subject, Father, Mother, Child, Witness…). Person–Person: relationship, term **Relationship type** (Spouse, Parent, Child, Sibling…). Person–Organization: membership, term **Membership role**. Place–Place: term **Place relationship type** (Part of, Succeeded by). Event–Place and Organization–Event: no term, so no sheet |
| The term is the only thing asked | No connection type needs anything but its one term. The sheet has one field |
| Terms | The term Property's list, as the card's term list shows it. A researcher can add a term; Place relationship type is locked, and adding to it is refused with the engine's reason |
| Selected Citation | The Citation picked in the Citations control. A new connection cites it. An Artifact with no Citations has none selected |
| Where the card lands | Halfway between the two cards, as today |
| After a save | The sheet closes; the connection card appears, selected; Connect disarms; a success toast names the sentence and the connection's ref (CRL-2HW8M) |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Sheet title, a new connection | New connection |
| Sheet title, Edit | Edit connection |
| Sheet subtitle | The sentence as the card will read it, updating as the term changes: "John Hale participated as father at Baptism of Thomas Hale". With no term chosen: the card's sentence with no term ("John Hale participated in Baptism of Thomas Hale") |
| Term field label | The term Property's label: Role · Relationship type · Membership role · Place relationship type |
| Term field placeholder | Choose a term |
| Last row of the term list | New term… |
| New term field label · placeholder | New term · Type the new term |
| Citation line under the fields | Cites CIT-7K2QM · Household of John Hale (the Citation's ref and label, or its ref alone with no label) |
| Buttons, new | Connect · Cancel |
| Buttons, Edit | Save · Cancel |
| A failed save | The engine's message in a danger Callout above the buttons |
| Toast after a connection saves | Title "Connection saved"; body "John Hale participated as father at Baptism of Thomas Hale · CRL-4PX7D" |
| No Citation to cite (toast, danger) | Title "No Citation to cite"; body "Add a Citation in the Citations control, then connect." |
| Sentence menu, a type with a term | Edit · Move to Citation… (in that order) |
| Sentence menu, a type with no term | Move to Citation… |

### 2.2 What this board is not

- The connection card, its extra rows and their open row (S19-D3 `cd-12`, shipped by the same PR).
- Choosing a Citation in the sheet: a connection cites the selected Citation; Move to Citation… moves it after.
- Changing a connection's ends: delete it and connect again.
- The keyboard Connect picker (S19-D10, S19-21).
- The refusal of a pair no rule connects: today's toast, unchanged.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-15** | CN-1 – CN-8, CN-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CN-1 | **No term: saved at once.** Connect armed, click the Baptism of Thomas Hale, then St Mary's, Ross Township: no sheet; the connection card appears halfway, selected, Connect disarms, and § 2.1's toast shows. Draw the graph after it, with the toast. |
| CN-2 | **The Connect sheet.** Click John Hale, then the Baptism of Thomas Hale: the sheet opens over the graph with § 2.1's title, the sentence as subtitle, the term field (a ComboBox labeled Role, cursor in it, nothing chosen), the Citation line, Cancel and Connect. Connect is off until a term is chosen. The list opens on typing or an arrow, as every combo box does, and its last row is **New term…**, always shown, whatever is typed. Draw it with the list open, "fa" typed, Father highlighted, New term… last. |
| CN-3 | **A term chosen.** With Father chosen the subtitle reads the whole sentence and Connect is on. Return takes Connect. Draw it. |
| CN-4 | **New term in the sheet, no second sheet** (user, 2026-12-12). Choosing New term… keeps this sheet: New term… is an action, as on the card's list, so the combo box keeps its placeholder (or the term chosen before) and a New term field appears under it with the cursor in it, the typed text carried over ("Godparent"). Connect is on once the field holds a word; Connect adds the term to the list and saves the connection with it. Choosing a listed term again removes the field and its text. Draw the sheet with the field showing "Godparent". |
| CN-5 | **Saving and a failed save.** Connect (or Save) shows the kit's running state while the write runs. A failure keeps the sheet open with the choice kept and the engine's message in a danger Callout above the buttons. When the new term was added but the connection failed, the term is now in the list and chosen, and the New term field has gone. Draw the failure with the Callout. |
| CN-6 | **Cancel.** Cancel and Escape close the sheet; Connect stays armed with John Hale still picked, so another second card can be clicked. With a word typed in the New term field the kit's "Discard changes?" asks first; a term chosen from the list alone does not ask. |
| CN-7 | **Edit a saved connection.** Right-click a connection card's sentence: the menu reads Edit, Move to Citation…, when the type has a term; Move to Citation… alone when it has none. Edit opens the same sheet titled Edit connection, the current term chosen, the sentence as subtitle, the Citation line naming the Citation of the connection's term row (or of its sentence, when it has no term row yet), and Save off until the term changes. Save closes the sheet; the card's sentence reads the new term; no toast. New term… works as in CN-4. Draw the menu over the baptism connection's sentence, and the sheet changing Witness to Father. |
| CN-8 | **No Citation to cite.** The shown Artifact has no Citations. The second click saves nothing and opens no sheet; § 2.1's danger toast shows, and Connect stays armed with the first card picked. Draw the toast over the graph, the Citations control showing "No Citations on this Artifact yet." |
| CN-W1 | **Wide.** The sheet keeps its Regular width, centred over the window; the graph behind shows more cards. Nothing else changes at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph with the Connect sheet | The sheet centred over the window; the two picked cards behind it | The same sheet at the same width; the canvas behind shows more cards | Nothing: a form keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): the S19-D3 board's graph. Cards **John Hale** (Person), **Mary Ward** (Person), **Baptism of Thomas Hale** (Event), **St Mary's, Ross Township** (Place); the connection CRL-4PX7D "John Hale participated as witness at Baptism of Thomas Hale". Artifact "Parish register, page 12" with Citation CIT-7K2QM "Household of John Hale", selected; Artifact "Family Bible, flyleaf" with no Citations. Role terms (seeded): Subject, Father, Mother, Child, Witness, Informant, Pallbearer.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `cn-1a` | CN-2 | Regular pane 1102 × 900: the sheet over the graph for John Hale and the Baptism of Thomas Hale, the list open on "fa" |
| `cn-1b` | CN-W1 | Wide pane 2296 × 1440: the same |
| `cn-2` | States (the sheet alone, one small section) | A term chosen (CN-3); New term showing "Godparent" (CN-4); running, and the failure Callout (CN-5); Edit connection, Witness to Father (CN-7) |
| `cn-3` | CN-7 | The baptism connection card alone, its sentence right-clicked, the menu reading Edit, Move to Citation… |
| `cn-4` | CN-1 | Regular pane: the graph after Event–Place saved: the new card selected, Connect off in the toolbar, the success toast |
| `cn-5` | CN-8 | Regular pane: the no-Citation toast, Connect still armed, John Hale picked |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The Connect sheet | Recipe | Ship | `PVFormDialog` through the graph's one `pvFormDialog` (`EvidenceGraphView`), as the Move and value sheets are | Short form. Not a second sheet presenter, not a nested sheet |
| Term field | Component | Extend | `PVComboBox` with a pinned last row | The pinned row is the kit's, with the canvas picker's rules (`GraphCanvasPickerView.pinnedOption`): listed last, never filtered, an action that is never the box's value, skipped by Tab. Not a separate button, not a Select |
| New term field | Component | Ship | `ObservationNewTermField` (`PVField` + `PVInput`, pulled out of the card's New term sheet so both share it) | Under the term field. Not a second sheet, not a FormDialog |
| Citation line | Component | Ship | The field's help text, muted | Not a Callout, not a selector |
| A failed save | Component | Ship | `PVCallout` danger | As the Move sheet's refusal |
| Saved and refusal toasts | Recipe | Ship | `session.toasts` success / danger | As the Move toast and today's refused-pair toast |
| Sentence menu | Recipe | Extend | `.pvActionMenu` as S19-14 presents it (`EvidenceRowMenu`) | One more item; not `NSMenu` |
| Connection card | Snowflake | Ship | S19-D3 `cd-12` | Not redrawn here |

**Non-goals.** No new kit component: the pinned row extends ComboBox. No Citation selector in the sheet. No Description field: it is gone with the card's edit sheet.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line (the sheet's width, where the New term field sits, the Citation line's look). S19-15's plan copies CN-1 – CN-8, CN-W1, the copy and the inventory, and moves from `Blocked — on board S19-D7` to `Planned`. When S19-15 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
