# S19-D6 — The Move to Citation sheet

**Kind:** Claude Design board (**enhancement** of the Evidence graph board: add Move to Citation… to a saved row's menu, the connection sentence's menu, and the Move sheet over the graph; the S19-D3 card frames are unchanged)
**Spike:** Provenencia Spike 19, Slice 3 — Entry on the cards
**View:** the Evidence graph (a sheet over it, and the card's menus that open it)
**Implements later as:** PR **S19-14**
**Board:** — (not drawn). The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", a new section "Spike 19 · S19-D6"
**Review:** with the plan, in [`../prs/S19-14-move-to-citation.review.md`](../prs/S19-14-move-to-citation.review.md)
**Depends on:** S19-13 (landed #1268): the row menu (Edit, Delete…) and the targeted row, from the S19-D3 board's frame `cd-11`; S19-07 (landed #1228): the Citations control's Artifact switcher and Citation rows
**Related:** working rule "A row's context menu holds Edit, Delete and Move to Citation…" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [feature §3, the row's context menu](../evidence-entry-on-cards.md#the-rows-context-menu); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: add Move to Citation… to the two menus and draw the Move sheet. Do not redraw the card, the canvas, the Citations control or the header. The targeted row and the targeted connection sentence keep the look the S19-D3 board drew in frame `cd-11` (the kind's chip fill and a 2 pt inset ring in kind ink).

## 1. Objective

A researcher who saved a row on the wrong Citation moves it to the right one, without deleting and typing it again. Right-click a saved row on a card: its menu gains **Move to Citation…**. Right-click a connection card's sentence ("John Hale married Mary Ward"): a menu opens with **Move to Citation…** alone. Either opens the **Move sheet** over the graph: an Artifact selector and a Citation selector, opening on the row's own Artifact with its current Citation marked. Move changes which Citation the row cites. The row keeps its ref (OBS-4K8TD), its notes, the Identity Claims that pin it and a portrait it sets. Each row moves on its own: a connection's extra row (a Date on a marriage) moves alone, and the sentence moves alone, its extra rows staying where they are (user, 2026-12-12).

**What stays.** The card: a moved row stays on its card where it was, since a card shows every Citation's rows unmarked. The Citations control keeps its selected Citation, which is what new rows cite (user, 2026-12-12). The connection card's own Edit Citation and Delete buttons.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Row | One Observation: a Property and its value on one Subject, citing one Citation ("Occupation: Farmer" on John Hale, OBS-4K8TD, citing CIT-7K2QM) |
| Citation | A place on an Artifact's page where a record says something. An Artifact (a census page image, a register scan) has a few Citations, listed oldest first, each with a ref, an optional label, a first line of its transcription and its count of observations |
| This graph's Artifacts | The Artifacts the Citations control lists, the same ones in the same order. A row moves only to a Citation of this graph |
| Connection sentence | A connection card's sentence stands for the two or three rows that make the connection (John as spouse, Mary as spouse, and its type). They always move together, as one |
| Picture row | A Likeness or Picture row is a region cut from its Artifact's page. It moves only to a Citation on the same Artifact (user, 2026-12-12); one on another page of it is refused on Move, with the reason |
| After Move | The sheet closes and a toast says what moved. The card looks the same; the two Citations' observation counts in the Citations control change by one each |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Row menu, saved row | Edit · Move to Citation… · Delete… (in that order) |
| Sentence menu, connection card | Move to Citation… |
| Sheet title | Move to Citation |
| Sheet subtitle, a row | The row's words: "Occupation, Farmer" |
| Sheet subtitle, a sentence | The sentence: "John Hale married Mary Ward" |
| Field labels | Artifact · Citation |
| The row's own Citation in the list | Its usual words, with a "Current" mark; choosing it leaves Move off |
| Hint under the Artifact selector, picture row | A picture stays on its Artifact. |
| Hint under the Citation selector, sentence | Moves the connection. Its other rows stay on their own Citations. |
| Confirm · Cancel | Move · Cancel |
| A refused or failed Move | The engine's message in a danger Callout above the buttons; picture on another page: "A picture moves only to a Citation on its own page." |
| Toast after a row moves | Title "Observation moved"; body "OBS-4K8TD now cites CIT-9P4RX." |
| Toast after a sentence moves | Title "Connection moved"; body "CRL-2HW8M now cites CIT-9P4RX." (the connection's ref) |

### 2.2 What this board is not

- Moving a row to another Evidence graph, or making a new Citation from the sheet.
- A menu on a card's header, its Add property row, its footer or the empty canvas.
- Edit or Delete on the sentence's menu: the card's own buttons do those (user, 2026-12-12).
- Marking which Citation a row cites on the card.
- Opening the menus from the keyboard (S19-18, S19-22).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-14** | MV-1 – MV-9, MV-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| MV-1 | **The row menu gains Move.** A saved row's menu (S19-D3 `cd-11`) reads Edit, Move to Citation…, Delete…, on a Subject card's rows and on a connection card's extra rows. Draw it over John Hale's Occupation row, the row targeted. |
| MV-2 | **The sentence's menu.** Right-click a connection card's sentence: it shows as targeted, as `cd-11` drew it, and the kit's action menu opens at the pointer with Move to Citation… alone. An uncited connection card (its dashed honesty note) opens none. Draw it over the marriage card's sentence. |
| MV-3 | **The Move sheet.** Move to Citation… opens one sheet over the graph: § 2.1's title and subtitle, the Artifact selector, the Citation selector, Cancel and Move. It opens on the row's own Artifact, its Citations listed oldest first with the row's own Citation marked Current, and nothing chosen; Move is off until another Citation is chosen (choosing the Current one leaves it off). The cursor is in the Citation selector. Draw it for Occupation, Farmer on CIT-7K2QM, with CIT-9P4RX chosen. |
| MV-4 | **The Artifact selector.** The Citations control's Artifact switcher, as it is: each Artifact a row with its thumbnail, title and count of Citations. Choosing another Artifact lists its Citations, nothing chosen. An Artifact with no Citations shows the Citations control's line "No Citations on this Artifact yet." in place of the Citation selector, and Move stays off. Draw the selector open, and the empty Artifact. |
| MV-5 | **The Citation selector.** Each Citation reads as the Citations control's rows do: label or ref, the first line of its transcription, its observation count. The board chooses between a selector that drops down and a short list shown in the sheet (about 5 Citations on an Artifact, up to 12); record the choice on the Board line. |
| MV-6 | **A picture row.** For a Likeness or Picture row the Artifact selector is off, held on the row's Artifact, with § 2.1's hint under it. Draw it. |
| MV-7 | **A sentence.** For a sentence the sheet is the same, with § 2.1's hint under the Citation selector. Draw it. |
| MV-8 | **Moving and a refused Move.** Move shows the kit's running state while the write runs. A refused or failed Move keeps the sheet open with the choice kept and the message in a danger Callout above the buttons. Draw the picture refusal. |
| MV-9 | **After Move.** The sheet closes; a success toast reads as § 2.1 says; the card is as it was; in the Citations control the two Citations' counts have changed. Cancel and Escape close the sheet with no question: nothing is typed in it. Draw the graph after a move, with the toast. |
| MV-W1 | **Wide.** The sheet keeps its Regular width, centred over the window; the graph behind shows more cards. Nothing else changes at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph with the Move sheet | The sheet centred over the window; the card behind it | The same sheet at the same width; the canvas behind shows more cards | Nothing: a form keeps its measure (rule 2) |

---

## 5. Suggested frames

**Data** (invent every record): the S19-D3 board's John Hale card. Artifact "1880 census, page 23" with Citations CIT-7K2QM "Hale household" (12 observations) and CIT-9P4RX "Ward household" (4 observations); Artifact "Marriage register, 1861" with CIT-3MD6Q "Hale–Ward marriage" (5 observations); Artifact "Family Bible, flyleaf" with no Citations. Rows Age 42, Occupation Farmer (OBS-4K8TD, on CIT-7K2QM), Likeness on CIT-7K2QM. The marriage card CRL-2HW8M, "John Hale married Mary Ward", with an extra row Date 1861.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `mv-1` | MV-1, MV-2 | The card alone, two panels: John Hale's Occupation row targeted with the row menu; the marriage card's sentence targeted with its one-item menu |
| `mv-2a` | MV-3, MV-5 | Regular pane 1102 × 900: the Move sheet for Occupation, Farmer over the graph, CIT-7K2QM Current, CIT-9P4RX chosen |
| `mv-2b` | MV-W1 | Wide pane 2296 × 1440: the same |
| `mv-3` | States (the sheet alone, one small section) | The Artifact selector open (MV-4); the empty Artifact (MV-4); a picture row (MV-6); a sentence (MV-7); Move running and the picture refusal (MV-8) |
| `mv-4` | MV-9 | Regular pane: the graph after the move, with the toast and the control's counts (CIT-7K2QM 11, CIT-9P4RX 5) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| The Move sheet | Recipe | Ship | `PVFormDialog` through the graph's one `pvFormDialog` (`EvidenceGraphView`), as the New term and value sheets are | Short form. Not a second sheet presenter, not a custom panel |
| Row menu and sentence menu | Recipe | Extend | `.pvActionMenu` as S19-13 presents it (`EvidenceRowMenu`) | One more item on the row menu; the sentence menu is the same menu with one item. Not `NSMenu` |
| Targeted row, targeted sentence | Snowflake | Ship | `EvidenceCardView`'s targeted paint (S19-13) | As `cd-11`; nothing new drawn |
| Artifact selector | Component | Ship | `PVSelect` with `EvidenceGraphArtifactMenuRow`, as the Citations control's switcher | Not a new picker |
| Citation selector | Component | Ship | `PVSelect` with a two-line row, as the composer's Citation select; or the control's Citation rows as a short list (MV-5) | Reuse the control's row words (`CitationLineDisplay.listed`); no new row look |
| Current mark | Component | Ship | `PVBadge` neutral | Not a custom tag |
| Hints | Component | Ship | The field's help text under the selector | Not a Callout |
| A refused Move | Component | Ship | `PVCallout` danger | As the value sheet's failed save |
| Toast | Recipe | Ship | `session.toasts` success | As the row delete's toast |

**Non-goals.** No new kit component. No Citation picker of the sheet's own. No mark on the card for which Citation a row cites.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line (the sheet's width, MV-5's selector or list, the Current mark, the empty Artifact's line). S19-14's plan copies MV-1 – MV-9, MV-W1, the copy and the inventory, and moves from `Blocked — on board S19-D6` to `Planned`. When S19-14 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
