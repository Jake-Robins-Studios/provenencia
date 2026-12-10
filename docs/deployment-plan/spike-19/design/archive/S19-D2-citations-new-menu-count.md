# S19-D2 — New Citation, a Citation's context menu and its Observation count

**Kind:** Claude Design board (**enhancement** of the S19-D1 Citations control frames on the Evidence graph board: extend `cc-1a`, `cc-1b`, `cc-3` and `cc-4`; the rest of the graph is unchanged)
**Spike:** Provenencia Spike 19, Slice 2 — The Citations control
**View:** the Evidence graph (the Citations control)
**Implements later as:** PR **S19-07**
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D2", frames `cn-1a` (Regular, expanded), `cn-1b` (Wide), `cn-1c` (beside the notices and legend), `cn-2` (Regular, collapsed), `cn-3` (the context menu, expanded and collapsed), `cn-4` (states); its notes are the board's file "S19-D2 board decisions". Agreed 2026-12-10. Decisions: New Citation, expanded, sits in the header's actions left of Hide Citations, a secondary small `PVButton` with `.plus` and its label; collapsed, an icon-only 36 × 28 outline button (`barButton`) in the top row after Open, so the top row is switcher, Open, New Citation, Show Citations. The count, expanded, is a muted caption trailing the ref line in the composer's words ("No observations" faint); the label truncates first and the row stays 56pt. Collapsed, the number alone, trailing and vertically centred, 0 faint; hover help adds the words. The context menu is the kit's right-click menu (`.pvRightClickMenu`) on each row and compact button, Edit Citation then Delete Citation…; the right-clicked row takes only the hover fill. No ⋯ button. The board draws the control bottom-right with the notices top-right, from S19-D1's original frames; the app's corner wins (S19-06's manual check, user 2026-12-10: control top-right, notices bottom-right under it): S19-07 does not move the control.
**Review:** with the plan, in [`../prs/S19-07-new-edit-delete-citation.review.md`](../../prs/S19-07-new-edit-delete-citation.review.md)
**Depends on:** S19-06 (landed #1223): the control as built, from S19-D1's board (top right of the canvas, 336pt expanded, 184pt collapsed)
**Related:** working rules "The Citations control floats over the canvas…", "The selected Citation is UI state…" and "Every move between the cards and the composer is a history entry" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [feature §2](../../evidence-entry-on-cards.md#2-the-citations-control); [the composer as a page of the graph](../../composer-in-graph.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: extend the S19-D1 Citations control frames. Do not redraw the graph, the cards or the header.

## 1. Objective

The Citations control (S19-D1, built) lists the shown Artifact's Citations and selects one. This board adds the three things a researcher still leaves the control for:

1. **New Citation**, always visible, expanded and collapsed. It opens the Citation composer on a new Citation on the shown Artifact. Saving it returns to the graph with the new Citation selected.
2. **A Citation's context menu**: right-click (or Control-click) a Citation in the list for **Edit Citation** and **Delete Citation…**. Both act on the Citation that was clicked, so the click says which one. Edit Citation opens the composer on it. Delete Citation… shows the Citation's delete impact (what else goes with it) and deletes it once confirmed, without leaving the graph.
3. **Each Citation's Observation count**: how many Observations cite it, expanded and collapsed.

The rows carry no Edit or Delete buttons and the control has no ⋯ menu: the actions live only in each row's context menu.

**What stays.** Everything S19-D1 drew: the place, the widths, the switcher, Open, the rows' look, the selected look, collapse and expand, the states. The Citation composer itself is not on this board; it opens as it does today.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Citation | A place on one Artifact (a page, a region) with its transcription. One graph, one Artifact. About 5 per Artifact; draw up to 12 |
| Observation count | How many Observations (the rows on the cards: "Occupation: Farmer") cite this Citation. 0 is common for a new Citation; 20 or more is rare but real on a census page |
| New Citation | Opens the composer on a blank Citation on the **shown** Artifact. Nothing is created until the researcher saves there; backing out creates nothing and leaves the selection as it was |
| Edit | Opens the composer on the Citation that was right-clicked. Saving returns to the graph, and Back too; the Citation the composer showed last is then selected |
| Delete | A Citation's Observations are deleted with it. The app first fetches its delete impact and shows it in the kit's DeleteImpact sheet: a confirm when the delete is allowed, a notice when something blocks it. Deleting the selected Citation leaves the Artifact's only remaining Citation selected, or none |
| Composer | A full-window page; Back returns to the graph. It is not drawn here |

### 2.1 Copy

| Where | Text |
| --- | --- |
| New Citation button (label, help, VoiceOver) | New Citation |
| Menu item | Edit Citation |
| Menu item | Delete Citation… |
| Observation count, 0 | No observations (the composer's existing words) |
| Observation count, 1 or more | 1 observation · 3 observations (the composer's existing words) |
| A Citation row, VoiceOver | "CIT-7K2QM, Household of John Hale, 3 observations, John Hale, head, 42, farmer…, selected" |
| DeleteImpact sheet | The kit recipe's own words, with the Citation's ref and the start of its transcription as the title |

### 2.2 What this board is not

- The Citation composer, its fields, its two columns (S19-D9) or its breadcrumb.
- Any change to a card, its Add property row, or a card's note that a Citation is needed first (S19-D3).
- Keyboard focus, focus rings, menu bar commands or shortcuts for New Citation (S19-19, S19-22). The button is an ordinary button.
- Any mark on a card for which Citation backs a row.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-07** | CN-1 – CN-8, CN-W1 on the Citations control | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CN-1 | **New Citation, expanded.** Always visible while the control shows, on every state where an Artifact is shown: with Citations, with none, while the list loads, and when its read failed. The board places it (in the header's actions beside Hide Citations, on the switcher row, or as a row under the list). It is one of the control's 28pt buttons: secondary, with the plus icon and its label when it fits, icon-only with help when the header's actions are the place. |
| CN-2 | **New Citation, collapsed.** In the 184pt collapsed control, New Citation is still one click: an icon-only 28pt button with help "New Citation", in the top row beside the switcher, Open and Show Citations, or as the first or last compact button of the list. The board picks. |
| CN-3 | **No Citations.** With no Citations on the shown Artifact, the control shows the switcher, Open, the "No Citations on this Artifact yet." note and New Citation. Nothing else is added. |
| CN-4 | **The Observation count, expanded.** Each Citation row shows its count, from § 2.1. The board places it within the 56pt row without growing it: on the ref line, trailing, as a muted caption or a Badge; the transcription line keeps its one line. A count of 0 reads faint. |
| CN-5 | **The Observation count, collapsed.** Each compact 48pt button shows its count as a number alone (a small Badge or a trailing caption), not the words, without growing the button or the 184pt width. The ref and the label keep their one line each. Hover help still names the ref and the label, and adds the count in words. |
| CN-6 | **The context menu.** Right-click (or Control-click) on a Citation row, expanded, or on a compact button, collapsed, opens the kit's action menu at the pointer with **Edit Citation** and **Delete Citation…**, in that order, one flat list. Both act on the row clicked, selected or not. Right-click does not change the selection by itself. VoiceOver offers the same two items as actions on the row. Draw the menu open on an unselected row (`CIT-3XF8N`), expanded, and on a compact button, collapsed. |
| CN-7 | **Delete….** Delete… shows the kit's DeleteImpact sheet over the graph (as a card's Delete does today): its confirm with the impact listed when the delete is allowed; its notice when blocked. The board draws neither: it is the kit recipe unchanged. After a delete the list shows one Citation fewer and the selection falls as § 2 says. |
| CN-8 | **Nothing else changes.** No Edit or Delete button on a row or in the header, and no ⋯ menu button. No hover-revealed controls on a row. The selected look and the row heights stay as S19-D1 drew them. |
| CN-W1 | **Wide.** As S19-D1's CC-W1: the control keeps its Regular size and place; nothing is added at Wide. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph | The header band; the canvas with the add-card toolbar, the Citations control (now with New Citation and the counts) and the notices slot | The same floats at the same sizes; the canvas shows more cards | Nothing: the control keeps its size and corner |

---

## 5. Suggested frames

**Data** (invent every record): as S19-D1's board. Page 23's Citations, oldest first: `CIT-7K2QM` "Household of John Hale", 12 observations; `CIT-9PW4D` (no label), 3 observations; `CIT-3XF8N` "Boarder", no observations. Enumerator's notes: one Citation, 1 observation.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `cn-1a` | CN-1, CN-4 | Regular pane 1102 × 900: S19-D1's `cc-1a` with New Citation and the counts, `CIT-9PW4D` selected |
| `cn-1b` | CN-W1 | Wide pane 2296 × 1440: the same |
| `cn-2` | CN-2, CN-5 | Regular pane: collapsed, 3 Citations with their counts, `CIT-9PW4D` marked, New Citation visible |
| `cn-3` | CN-6 | The control alone: the context menu open on `CIT-3XF8N` (unselected, `CIT-9PW4D` stays selected), expanded; and on a compact button, collapsed |
| `cn-4` | States (the control alone, one small section) | No Citations with New Citation (CN-3); loading with New Citation (CN-1); read failed with New Citation (CN-1); 12 Citations expanded and collapsed with counts, one at 20 or more (CN-4, CN-5) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Citations control | Snowflake | Extend | `macos/App/Features/EvidenceGraph/EvidenceGraphCitationsControl.swift` `EvidenceGraphCitationsControl` | Gains New Citation and the counts |
| New Citation | Component | Ship | `PVButton` secondary `.md`, `.plus` icon; icon-only with help when space is tight | One of the control's 28pt buttons, as `barButton` draws them. Not a new "add" control |
| Citation row (expanded) | Snowflake | Extend | `EvidenceGraphCitationRow` in the same file | Adds the count within the 56pt row |
| Compact Citation button | Snowflake | Extend | `EvidenceGraphCitationRow` (compact) | Adds the count as a number within the 48pt button |
| Observation count | Component | Ship | `PVBadge` (neutral) or a muted caption `Text`; words from `L10n.CitationComposer.citationStepperCount(count:)` | The composer's Citation list already shows this count (`CitationComposerEvidenceColumn`). A count is a Badge or text, not a Chip |
| Context menu | Recipe | Ship | `.pvRightClickMenu(title:accessibilityIdentifier:items:)` with `PVActionMenuItem` (`DesignSystem/Components/ContextMenu/PVActionMenu.swift`), flat | Right-click and VoiceOver actions from one item list, as the Source page's cover thumbnail does. Not SwiftUI's `.contextMenu`, not a ⋯ button, not hover buttons |
| Delete impact | Recipe | Ship | `DeleteImpactFlow` and the graph's existing DeleteImpact sheet (`EvidenceGraphView`) | The card's Delete already uses it; the Citation's Delete is the same sheet |

**Non-goals.** No new kit component. No Edit or Delete buttons. No count on the Artifact switcher's rows beyond the Citation count it already shows. No change to the composer.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line (where New Citation sits expanded and collapsed, its label or icon-only, where and how the count sits in each row). S19-07's plan copies CN-1 – CN-8, CN-W1, the copy and the inventory, and moves from `Blocked — on board S19-D2` to `Planned`. When S19-07 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
