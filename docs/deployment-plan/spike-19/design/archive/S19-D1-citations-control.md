# S19-D1 — The Citations control on the Evidence graph

**Kind:** Claude Design board (**enhancement** of the Evidence graph frames: a new floating control over the canvas, and the header loses its file controls. Extend those frames; the cards, the add-card toolbar and the canvas are unchanged)
**Spike:** Provenencia Spike 19, Slice 2 — The Citations control
**View:** the Evidence graph
**Implements later as:** PR **S19-06**
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D1", frames `cc-1a` (Regular, expanded), `cc-1b` (Wide), `cc-2` (beside the notices and the legend), `cc-3` (collapsed), `cc-4` (states); its notes are the board's file "S19-D1 board decisions". Agreed 2026-12-10. Decisions: the control sits bottom-right, 20pt in from both canvas edges, at Regular and Wide (changed in S19-06's manual check, user 2026-12-10: the control sits top-right and the canvas notices move to the bottom right under it). Expanded it is 336pt wide: `PVCard` with 8pt padding and the toolbar's float shadow, a `PVSectionHeader` heading (34pt), a 28pt switcher row, then Citation rows of 56pt with one hairline rule between them and no row borders; 8 rows show before the list scrolls (at most 568pt). Selected: the kit's selected-row fill (`surfaceSelected`) plus a check in a leading gutter, the gutter held open on every row, as Select's committed row. Collapsed it is 184pt wide (at most 472pt): one 28pt row with the icon-only Select (layers glyph, same menu), an icon-only Open and Show Citations, then one two-line button per Citation (48pt, a hairline between): the ref in mono over the label, or italic "No label", cut with an ellipsis; no numbers, no check; selected is the fill alone. Every button in the control is 28pt tall. Hide Citations is a right chevron, Show Citations a left one (the control collapses toward the right edge). The board opens the Artifact menu to the left, a work-around for its page clipping the menu; the app keeps `PVSelect`'s own placement, a window of its own kept on screen, to be judged in QA (user, 2026-12-10). The header frames with the file controls are deleted. Where the board's kit lacked a piece the app has, the app's piece wins: the failed read is `PVRetryCallout.readNotice(compact:)` (drawn as a compact Callout and a link button), and a fileless Artifact uses the composer's generic-file mark, not the board's file-x icon (CC-3)
**Review:** with the plan, in [`../prs/S19-06-citations-control.review.md`](../../prs/S19-06-citations-control.review.md)
**Depends on:** S19-01 (landed #1193): the header's file controls are `EvidenceGraphArtifactModel` and `EvidenceGraphArtifactPicker`; S19-24Q (landed #1218): an Artifact's Citations are listed oldest first
**Related:** working rules "The Citations control floats over the canvas…" and "The selected Citation is UI state…" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); [feature §2](../../evidence-entry-on-cards.md#2-the-citations-control); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

A researcher picks the Citation they are working from in a small control that floats over the Evidence graph, the way the add-card toolbar floats at its top left. The control holds the Artifact switcher and Open, which move out of the header, and the shown Artifact's Citations, oldest first. One Citation is selected; clicking another selects it and does nothing else. Later PRs make Add property, Connect and placing a card cite the selected Citation; in this PR a card's Add property opens the Citation composer on it. The control collapses to a small strip in which every Citation is still one click.

**What stays.** The header's title, the Source's title, the card count, Promote all and Jump to Source page. The add-card toolbar, the cards, the edges, the canvas notices slot at the top right (the "Can't open the file" callout, the read error, the No Artifact callout, the armed Place and Connect banners) and the row-marks legend at the bottom left.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Artifact | One file or object of a Source: a page image, a PDF, a photograph. An Evidence graph links one or more of its Source's Artifacts. Most graphs link one or two; a census household graph links one page |
| Artifact with no file | An Artifact can be a reference with no file attached. It can still carry Citations. It has nothing to open |
| Citation | A place on one Artifact (a page, a region) with its transcription. A Citation belongs to one graph and one Artifact. A graph rarely has more than about 5 Citations on one Artifact; draw up to 12 to show the list's limit |
| Citation's words | Its ref (`CIT-7K2QM`, monospace), its label when the researcher gave one ("Household of John Hale"), and its transcription, often several lines of copied text. Many Citations have no label |
| Order | Oldest first, always the same order, so a researcher learns where each one sits |
| Selected Citation | One per Artifact, remembered while the app is open: switching back to an Artifact selects the one last selected there. An Artifact visited for the first time selects its only Citation if it has exactly one, and otherwise none. It is not a tool: it changes no cursor and arms nothing |
| Collapsed | The researcher's choice, the same on every graph, kept after quitting |
| Open | Hands the shown Artifact's file to its own app (Preview, a PDF reader). Takes a moment; a second click waits |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Control's title (VoiceOver group, and the expanded heading if the board shows one) | Citations |
| Collapse button | Hide Citations |
| Expand button | Show Citations |
| Previous and next Artifact buttons (help and VoiceOver) | Previous Artifact · Next Artifact |
| Open (as today) | Open; help "Open in its app" |
| Open on an Artifact with no file (help) | This Artifact has no file to open. |
| No Citations on the shown Artifact | No Citations on this Artifact yet. |
| A Citation with no transcription, second line | No transcription yet (the composer's existing words) |
| List read failed: title | Citations could not be read |
| List read failed: button | Try again |
| A selected Citation, VoiceOver | "CIT-7K2QM, Household of John Hale, John Hale, head, 42, farmer…, selected" |

### 2.2 What this board is not

- **New Citation** and a Citation's context menu (Edit, Delete): S19-D2. Do not draw a New Citation button, a "+" or a menu.
- Any change to a card, its Add property row or its rows (S19-D3).
- Keyboard focus rings, focus sections or menu commands for the control (S19-19, S19-22). The control's buttons are ordinary buttons.
- The Citation composer.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-06** | CC-1 – CC-11, CC-W1 on the Evidence graph | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CC-1 | **Floats over the canvas.** One control over the canvas, on the same raised card surface as the add-card toolbar (card fill, hairline border, medium radius, soft shadow). The board places it. It must not cover the add-card toolbar, the canvas notices slot at the top right (draw the 360pt "Can't open the file" callout and the armed Place banner beside it) or the row-marks legend at the bottom left. It keeps its size when the canvas scrolls or zooms. |
| CC-2 | **The header loses its file controls.** The Artifact select and Open leave the header. The header keeps the title, the Source's title, the card count, Promote all and Jump to Source page. |
| CC-3 | **Artifact switcher.** At the top of the control: the shown Artifact's title in a Select whose menu lists every Artifact the graph links, in the Source's order, each row as today's header menu draws it (thumbnail, title, Cover, `filename · KIND · size`, the Citation count). An Artifact with no file shows the kit thumbnail's no-file glyph (as the composer's Artifact menu does) and no file line. Previous and next buttons step through the same list; each is disabled at its end. With one Artifact the switcher shows its title and no step buttons. |
| CC-4 | **Open.** Beside the switcher, as today's header Open: a small secondary button with the external-link icon and a spinner while it opens. On an Artifact with no file it is disabled with § 2.1's help. A file that cannot be opened still shows the "Can't open the file" callout in the notices slot, not in the control. |
| CC-5 | **The Citations.** Below the switcher, the shown Artifact's Citations, oldest first. Each row: the ref (monospace) then the label when it has one, on one line; under it the start of the transcription, on one line, cut with an ellipsis. With no transcription, the second line is "No transcription yet" (faint), the words the composer's Citation menu already uses. The whole row is one click target. |
| CC-6 | **Selected.** The selected row reads selected by more than colour: an accent fill or rule and a check mark, or the kit's selected-row look. Clicking a row selects it; clicking the selected row keeps it selected. Nothing else happens: no dialog, no navigation, no cursor change. Draw one state with a selected row and one with several Citations and none selected. |
| CC-7 | **No Citations.** The Artifact has none: the switcher and Open, then § 2.1's one-line note in place of the list. No empty-state illustration. |
| CC-8 | **Loading and failure.** While the list first loads, the list area shows a one-line skeleton or spinner at the list's height for one row. A failed read shows a compact danger callout inside the control with § 2.1's title, the error's sentence and Try again. |
| CC-9 | **Many Citations.** Up to 8 rows show at once (the board's choice; this brief asked for 6); more scroll inside the control, which stops growing. Draw 12. |
| CC-10 | **Collapsed.** One button collapses the control and one expands it (§ 2.1). Collapsed, the control is a small strip that takes far less room; every Citation is still there as one compact button that selects it, in the same order, the selected one marked as in CC-6. Hovering a compact button shows its ref and label. The shape is the board's call (numbered chips, ref chips, dots with a count). The Artifact switcher and Open stay reachable collapsed, in whatever compact form the board picks. Draw it collapsed with 3 Citations and with 12. |
| CC-11 | **No Artifact.** A graph that links no Artifact shows no control; the No Artifact callout shows in the notices slot as today. |
| CC-W1 | **Wide.** The control keeps its Regular size and its place relative to the canvas corner it sits in; the canvas shows more cards around it. It does not stretch or grow a second column. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph | Header band; canvas with the add-card toolbar, the Citations control and the notices slot floating over it | The same header and floats at the same sizes; the canvas shows more cards | Nothing: the floats keep their size and corners; the canvas takes the width |

---

## 5. Suggested frames

**Data** (invent every record). The Source **1880 census, Hale household** (SRC-4M9TZ) with two Artifacts: **Page 23** (`census-1880-p23.jpg`, JPEG, 2.4 MB, Cover, 3 Citations) and **Enumerator's notes** (no file, 1 Citation). Page 23's Citations, oldest first: `CIT-7K2QM` "Household of John Hale" — "John Hale, head, 42, farmer, b. Ohio; Mary Hale, wife, 38…"; `CIT-9PW4D` (no label) — "Thomas Hale, son, 12, at school…"; `CIT-3XF8N` "Boarder" — (no transcription). About 12 cards on the canvas: the Hale family, the household Event, the farm Place.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `cc-1a` | CC-1 – CC-6 | Regular pane 1102 × 900: the header without file controls; the control expanded on Page 23, `CIT-9PW4D` selected |
| `cc-1b` | CC-W1 | Wide pane 2296 × 1440: the same |
| `cc-2` | CC-1 | Regular pane: the control expanded beside the "Can't open the file" callout and the armed Place banner, and the row-marks legend at the bottom left |
| `cc-3` | CC-10 | Regular pane: the control collapsed, 3 Citations, `CIT-9PW4D` marked |
| `cc-4` | States (the control alone, one small section) | Several Citations, none selected (CC-6); Enumerator's notes shown, Open disabled (CC-4); no Citations (CC-7); loading (CC-8); read failed (CC-8); 12 Citations expanded and collapsed (CC-9, CC-10); the switcher's menu open (CC-3) |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Control surface | Component | Ship | `macos/App/DesignSystem/Components/Card/PVCard.swift` `PVCard` | The raised card with its shadow. Not a local rounded rectangle |
| Citations control | Snowflake | New | `macos/App/Features/EvidenceGraph/EvidenceGraphCitationsControl.swift` *(new)* | Composes everything below. One call site: a snowflake, not a kit primitive |
| Artifact switcher | Component | Ship | `PVSelect` with `EvidenceGraphFileMenuRow` (`EvidenceGraphArtifactPicker.swift`) | Today's header select, moved. The menu row learns the no-file case (CC-3) |
| Previous / next Artifact | Component | Ship | `PVIconButton` (`chevronBack`, `chevronForward`) | Not a stepper control |
| Open | Component | Ship | `PVButton` secondary, `.sm`, `.externalLink` | Moved from the header |
| Citation row | Snowflake | New | `EvidenceGraphCitationsControl.swift` *(new)* | One call site, a snowflake. A plain button with two text lines and the selected look; reuse the kit's selected-row tokens. Its words are the composer Citation menu's (`CitationStepMenuRow`): ref, label, transcription. Not a Select (the list is always open) and not a List (`PVList` takes the keyboard on appear and fills its area) |
| Compact Citation button (collapsed) | Snowflake | New | `EvidenceGraphCitationsControl.swift` *(new)* | The board chose a 184pt list of two-line buttons (ref over label, or "No label"), not chips: the Citation row's compact form, in the same file, with the fill and no check |
| Collapse / expand | Component | Ship | `PVIconButton` (`chevronForward` hides, `chevronBack` shows) | One glyph each way |
| Compact switcher and Open (collapsed) | Component | Ship | `PVSelect` (`icon: .layers`, `iconOnly`); `PVButton` secondary `.sm` `iconOnly` | The board's "outline icon button" is the app's icon-only secondary `PVButton`. The menu keeps `PVSelect`'s own placement |
| List read failed | Component | Ship | `PVRetryCallout.readNotice(…, compact: true)` | Not a Callout plus a local Button |
| No Citations note | Snowflake | Ship | `Text`, muted caption | Not an EmptyState: the control is too small for one |
| Header | Snowflake | Extend | `EvidenceGraphHeader.swift` | Loses the Artifact picker (CC-2) |
| Canvas notices | Snowflake | Ship | `EvidenceGraphCanvasNotices.swift` | Unchanged; the control must not cover it |

**Non-goals.** No new kit component. No New Citation, no context menu, no Edit or Delete button (S19-D2). No mark on a card for which Citation backs a row. No drawn focus ring on the control.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line: the corner the control sits in, its width, the row heights, the selected look, the collapsed shape, and the compact form of the switcher and Open. Record them here and in [`README.md`](../README.md). S19-06's plan copies CC-1 – CC-11, CC-W1, the copy and the inventory, and moves from `Blocked — on board S19-D1` to `Planned`. When S19-06 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
