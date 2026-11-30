# S16-D17 — Copy Source: the original's metadata as an editable board

**Kind:** Claude Design board (**enhancement** of the Copy Source dialog as S16-D16 left it: the shared Source fields, a "Copy from the original" group with the Metadata and Credibility ticks, and the Artifact checklist. The Metadata tick goes; in its place the dialog shows the original's metadata as a board, each value editable)
**Spike:** Provenencia Spike 16 (odds and ends), batch 8, slice 8a
**View:** the Copy Source dialog, opened by **Copy…** on a Source page or a Sources list row's menu
**Implements later as:** PR **S16-75** (Copy Source edits each metadata value)
**Board:** agreed 2026-11-30, revised the same day (two columns, frames distilled) — [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Dialogs*, section "Copy Source": frames `cm-1a` / `cm-1b` on open Regular / Wide, `cm-2` reading the board, `cm-3` editing a value, `cm-4` after edits, `cm-5` type changed to Book (and dimmed while it reads), `cm-7` the read failed, `cm-8` Copy with text open, `cm-cancel` Cancel after edits, `cs-3` an original with less, `cm-9` nothing to copy, drawn by `Source.dc.html` near `S16-D17`. Frame `cm-3` draws the row edit as a one-line input; the app's row edit is the shared board's own, unchanged (plan wins)
**Depends on:** S16-D16 as agreed and shipped in S16-74 (#1038): the Copy dialog's frames `cs-0` – `cs-9` on the *Source Detail* board, page *Dialogs*, section "S16-D16 · Copy Source". The board rows as the Artifact sheet's copy details draw them (S15-D20's needed and used marks, shipped in S15-39 #1035). Nothing open
**Related:** working rules "(Batch 8) The Copy request carries values, not ticks", "(Batch 8) A copy's metadata is the original's, with the sheet's draft laid over it" and "(Batch 8) The engine lays out the Copy sheet's board" in [`../deployment-plan.md`](../../deployment-plan.md#working-rules); Spike 15 rule "Boards flag needed fields; the engine decides the rows"; scope entry [S16-75](../../deployment-plan.md#s16-75--copy-source-edits-each-metadata-value); bar 46; [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

### This brief is an enhancement

Work on the *Source Detail* board, page *Dialogs*: add a section "S16-D17 · Copy Source metadata" beside the section "S16-D16 · Copy Source". Start from the S16-D16 frames as agreed (frame `cs-1a` is today's dialog). Make the Copy dialog two columns like the Artifact sheet, and put the metadata board into it **exactly as the Artifact sheet draws its copy details board** (the board under its field label, its saved rows, its empty suggestions, its needed and used marks, its Add field row). **Do not redesign the board, the Source fields, the date form, the Credibility tick or the Artifact checklist.** Keep the dialog's title, subtitle, buttons, the save-error Callout, and the loading and failure states of the "Copy from the original" group.

---

## 1. Objective

Today (S16-D16, shipped in S16-74) the Copy dialog shows the shared Source fields filled from the original, a divider, then **Copy from the original** over two ticks: **Metadata** ("This Source's values and field layout. Artifacts keep their own.") and **Credibility** ("Grade and argument"), then the Artifact checklist. The Metadata tick takes every value of the original as it is, or none.

So a researcher who copies a newspaper item to make its sibling (the same paper, another page) copies Page "3" and must open the copy afterwards to change it to "7".

What changes: **the Metadata tick goes, and the dialog shows the original's metadata as a board**, under the field label **Metadata**, between the Source fields and "Copy from the original". It is the board the Artifact sheet's copy details use: each saved value is a row that can be edited or cleared, the type's empty suggestions sit under the saved rows and can be filled or dismissed, Add field adds any field, and the rows the copy's type needs or uses are marked. The copy takes what the board shows when Copy is pressed. Nothing is written until Copy; Cancel drops the edits.

The board is the board of the copy, not of the original: it follows the **Type** the dialog shows. Changing the Type keeps every value on the board and replaces the empty suggestions with the new type's.

What stays: the Source fields and Clear date; the Credibility tick and its absent rule; the Artifact checklist; the dialog's title, subtitle, buttons, Callouts and dirty rule; what happens after Copy. The original's own metadata is never changed.

---

## 2. Domain facts

| Fact | What it means on this board |
| --- | --- |
| The original's metadata | Values the researcher entered on the original Source (Published in "Medicine Hat News", Page "3"), each with a field, in the original's order; plus the original's dismissed suggestions, which stay dismissed on the copy. |
| The board | One kit-composed board, the same on the Source page, the Artifact sheet, the graph form and the Citation composer. Saved rows first (drag to reorder), then the empty rows (the type's suggestions and the fields the type's citation formats read), then Add field. A needed row carries the "needed" mark and cannot be dismissed; a used row carries "used". |
| The copy's type | The Type the dialog shows. It decides which empty suggestions and which needed and used marks the board shows. The values do not depend on it: a value stays on the board under every type. |
| A type change | Picking another Type in the dialog reads the board again for that type. Every value stays where it is; the empty suggestions become the new type's; a value whose field the new type does not suggest stays as an ordinary saved row. |
| A value cleared | Not on the copy. A field the type suggests goes back to an empty suggestion; any other field leaves the board. Clearing on this board asks nothing: no write has happened yet. |
| The date | The Source's Published date in the dialog. A type whose citation format reads the date marks it on its own row elsewhere (S15-42); on this board it only decides whether a field that a format reads *or* the date is needed. |
| Dirty | The dialog asks before it closes when anything differs from what it opened with. On this board: a value changed, cleared or added, a row moved, a suggestion dismissed, or text typed in a row and not yet confirmed. |
| Text not confirmed | A board row holds typed text until Return (or its Save) puts it on the board. Copy with such text stops and says "Finish the open field first: save its value or clear it.", as the Artifact sheet does. |

### 2.1 What this board is not

- The Unknown and Supplied control on a row (S15-41) or the date's mark (S15-42).
- A new look for the board's rows, marks or legend: those are S15-D20's and S15-D22's.
- The Add Source dialog's metadata (not asked for).
- The original's metadata on the Source page.

---

## 3. Implementation gate

| S16-75 ships | Not S16-75 |
| --- | --- |
| CM-1 – CM-8, CM-W1 | A marks control on a row (S15-41); the Source date's mark (S15-42); metadata on Add Source |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| CM-1 | **Placement** (user, 2026-11-30). The dialog is an 880 pt sheet in two equal columns, as the Artifact sheet and the Evidence graph form. Left: the Source fields. Right: a Field labelled **Metadata** holding the board; under it a divider, then **Copy from the original** with one tick, **Credibility** (its hint and absent rule), and the Artifact checklist. A save Callout runs across the top over both columns. The Metadata tick and its hint are gone. |
| CM-2 | **On open.** The board shows the original's metadata under the original's type: its saved values in the original's order, then the type's empty suggestions the original did not dismiss, then Add field. Annotate it "Copy details board (shared with the Artifact sheet)". |
| CM-3 | **Edit a value.** A saved row edits in place, as every board edits a row (the shared board's own editor, unchanged): Return puts the new value on the board, Escape puts the old one back. Draw Page changed from "3" to "7". |
| CM-4 | **Clear, fill, dismiss, add.** A saved row's clear removes it at once, with no confirm. An empty suggestion takes a value typed and Return. An empty suggestion that is not needed can be dismissed. Add field picks any field not on the board and takes its value. |
| CM-5 | **A type change.** After picking another Type: every saved value stays, in its order; the empty suggestions are the new type's; a value the new type does not suggest stays a saved row; the needed and used marks are the new type's. While the board is read again it stays visible, dimmed and not editable (the kit's disabled look; no progress control, no skeleton over rows that are still right). |
| CM-6 | **Reading the board.** On open, before the board is read, the Metadata field shows the kit's form loading state under its label: "Reading the original's metadata". The Source fields are filled and editable meanwhile; Copy is disabled until the board is read. |
| CM-7 | **A failed read.** A read that fails (on open or after a type change) shows the kit's retry Callout under the Metadata label, in the board's place: title "The metadata could not be read.", message "The original or the chosen type may have changed. Your entries are kept. Try reading it again.", and **Read again**. Copy is disabled until a read succeeds. The board's edits survive the failure and come back with the next read. |
| CM-8 | **Copy and dirty.** Copy writes the copy with the values the board shows; the copy's page shows them in the board's order. Text typed in a row and not confirmed stops Copy with the danger Callout at the top of the dialog ("Finish the open field first: save its value or clear it.") and the body scrolls to it. A value the engine refuses at Copy (a URL that is not a link) opens its row with the error under it. Cancel after a board edit asks before it closes, with the kit's discard confirm. |
| CM-W1 | **Wide.** The sheet is a modal over the Source page or the Sources list; at Wide it is the same 880 pt sheet, centered. Nothing moves between widths. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Copy Source dialog | An 880 pt FormDialog centered over the page, two equal columns: the Source fields left; the Metadata board, Credibility and the Artifact checklist right; the body scrolls when taller than the window allows | The same sheet, centered | Nothing (CM-W1): a form keeps its measure (rule 2) |

---

## 5. Suggested frames

Draw over the Source page at Regular (pane 1102 × 900), the page dimmed behind the dialog; frame 1 also at Wide (pane 2296 × 1440). The original is "Medicine Hat News, 4 Jun 1912, p. 3", type Newspaper item, dated 4 Jun 1912, with Published in "Medicine Hat News", Page "3" and Column "2" saved, Place of publication dismissed, a credibility grade and two Artifacts. Newspaper item suggests Published in (needed), Place of publication, Page and Column; Book suggests Author (needed), Publisher, Editor, Edition, Volume, Series, Place of publication and Page.

| Frame | Requirement | What it shows |
| --- | --- | --- |
| 1a / 1b | CM-1, CM-2, CM-W1 | On open, read: the Source fields; Metadata with Published in (needed), Page and Column saved, then the type's other empty suggestions, Place of publication not among them; the divider; Credibility ticked; the two Artifacts ticked. Regular and Wide |
| 2 | CM-6 | On open, the board still reading: the fields filled, the Metadata field showing "Reading the original's metadata", Copy disabled |
| 3 | CM-3 | Page in edit, "7" typed |
| 4 | CM-4 | After frame 3's Return: Page "7"; Column cleared (back to an empty suggestion); Add field used to add Edition "Evening" |
| 5 | CM-5 | Type changed to Book: Published in, Page and Edition stay as saved rows in their order (Published in no longer marked needed); the empty suggestions are Book's, Author marked needed; Column is gone (Book does not suggest it and it holds no value); Place of publication stays dismissed |
| 6 | CM-5 | The moment of frame 5's read: the old rows shown dimmed, not editable |
| 7 | CM-7 | The read after a type change failed: the retry Callout in the board's place, Copy disabled |
| 8 | CM-8 | Copy with "Ev" typed in Author and not confirmed: the danger Callout at the top, the body scrolled to it |
| 9 | CM-2 | An original with no metadata, type with no suggestions: the Metadata field holds only Add field |

Under each frame, note what the board changed from S16-D16's frame `cs-1a`.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Copy Source dialog | Snowflake | Extend | `macos/App/Features/Sources/SourceCopyDialog.swift` `SourceCopyForm` | Becomes two columns through `PVFormColumns` at `SourceOwnerForm.dialogWidth` (880 pt), as `ArtifactSheet` (CM-1); loses the Metadata tick |
| Draft metadata board in a field | Snowflake | Extend | `macos/App/Features/MetadataBoard/DraftMetadataBoardField.swift` `DraftMetadataBoardField` | The Artifact sheet's and the graph form's labelled board; label "Metadata". It gains its read's loading and failure states under the label (CM-6, CM-7); the other sheets look the same |
| Metadata board | Recipe | Ship | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (`placement: .form`) | Rows, suggestions, needed and used marks, Add field, as every board draws them. No Copy-only variant |
| Loading and failure of the board | Component | Ship | `PVFormLoadArea` (`macos/App/DesignSystem/Components/FormLoadArea/PVFormLoadArea.swift`) | Inside the labelled board field, with its own loading text and retry copy (CM-6, CM-7); the same component the ticks use |
| Board not editable while re-read | Component | Ship | SwiftUI `.disabled` on the board | CM-5; no new component |
| Source fields | Snowflake | Ship | `macos/App/Features/Sources/SourceFields.swift` | Unchanged; its Type is what the board follows |
| Part tick | Component | Ship | `macos/App/DesignSystem/Components/CopyPartTick/PVCopyPartTick.swift` | Credibility only |
| Artifact checklist | Recipe | Ship | `macos/App/DesignSystem/Recipes/ArtifactChecklist/PVArtifactChecklist.swift` | Unchanged |
| Save-error Callout | Component | Ship | `PVCallout` | The dialog's own, for the unconfirmed text (CM-8) |
| Copy | — | Extend | `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings` | New: the board's loading text and its failure title and message (CM-6, CM-7). Removed: the Metadata tick's hint. Reused: "Metadata" as the field label, "Finish the open field first…" |

**Non-goals.** No new kit primitive, no Copy-only board or row, no confirm on clearing a value, no second board for the original beside the copy's, no toast.

---

## 7. Handoff

When the board is agreed, write its choices into the requirements it changed and the **Board** line, with the frame names. The S16-75 plan ([`../prs/S16-75-copy-source-metadata.md`](../../prs/S16-75-copy-source-metadata.md), [`plan-pr`](../../../../../.agents/skills/plan-pr/SKILL.md)) copies CM-1 – CM-8 and CM-W1 into its Scope and this inventory into its design, and moves from `Blocked — on board S16-D17` to `Planned`. When S16-75 lands, the brief moves to the spike's design archive.
