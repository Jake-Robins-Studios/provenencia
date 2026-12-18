# S19-D3 — The Subject and bridge card, every state the spike adds

**Kind:** Claude Design board (**rethink** of the Subject and bridge card frames on the Evidence graph board: replace the card frames; the rest of the graph, the add-card toolbar, the Citations control and the canvas notices are unchanged)
**Spike:** Provenencia Spike 19, Slice 3 — Entry on the cards
**View:** the Evidence graph (its cards)
**Implements later as:** PR **S19-08**
**Also gates:** S19-09, -10, -13, -15, -18 and -20. This is the one exception to one brief, one PR (working rule "One brief covers the whole card"): every requirement names the one PR that ships it, in § 3 and § 4
**Board:** agreed 2026-12-10, with the user's changes below. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frames `cd-1a` – `cd-9`, `cd-11` – `cd-13`; its notes are the board's file "S19-D3 board decisions.md". The board decided: Subject card 264 pt at rest and live, bridge 232 pt; rows a 9 pt mono-caps name over a 13 pt serif value, 48 pt for one line, 61 pt for two (user, 2026-12-18: were 56 and 68; the room under the value now matches the room over the name), 60 pt for a likeness, hairline rules; no pencil on a row; conflict an ochre bracket with end ticks and "1 of 2 values" in each row; live = kind-ink border, 2 pt kind ring, large shadow; selected = kind-ink border, 1 pt ring, medium shadow; the open row 48 pt in every step, as high as a one-line row (user, 2026-12-18: was 56), the card's tint one step deeper, focus as 2 pt rules above and below, the field flat on a 1 pt underline; the property and term lists a kind-tinted drawer hanging from the open row, 12 pt inset each side, kind-ink bar on the highlighted option; saving quiet (ring off, dimmed, "Saving"); an error an alert icon and danger rules in the row with the message in a floating panel under it, never changing height; the footer stays under the open row; a long promoted title is one line, cut with an ellipsis (user, 2026-12-10: it was two lines, then clamps); line widths 1 pt and 2 pt only. The user changed (2026-12-10): **the uncited look stays** (dashed border and dashed kind chip on a card with no Observations, today's VoiceOver fragment), drawn in the new card's language; **the badge on the kind mark goes** from every card (the check and the dashed circle). The board's flat field, drawer list and error panel (S19-08) and Negative checkbox (S19-09) are canvas kit pieces built in those PRs. **Shipped:** S19-15 built CD-23 and CD-24 (the connection card without Edit, the pencil or a description, and its open row in the card's own quiet colors). Frames 14, 21–24 and 26–28 still draw the earlier card; the new card replaces it there too.
**Review:** [`S19-D3-card.review.md`](S19-D3-card.review.md) — Fits, Ready
**Depends on:** S19-02 (landed #1196): each card part is a layout value the painter reads (`EvidenceSubjectCardLayout`, `EvidenceBridgeCardLayout`, `EvidenceCardPartLayouts.swift`); S19-04 (landed #1205): the canvas kit's input, type-ahead picker, floating list and toggle; S19-07 (landed #1228): the Citations control as built, with New Citation
**Related:** working rules "The row's key flow…", "The open row's draft is a `PVInlineDraft`", "One brief covers the whole card", "The canvas controls are bespoke where the card needs them", "No Property is made from the card; a term is", "The canvas picker's list floats and opens on typing" in [`../deployment-plan.md`](../deployment-plan.md#working-rules); [feature §3, §3a, §3b, §5, §7](../evidence-entry-on-cards.md#3-entry-on-the-subject-card); [canvas kit README](../../../../macos/App/Features/GraphCanvas/Kit/README.md); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

**This brief is a rethink of the cards only.** Replace the Subject card and bridge card frames. Keep the canvas, the grid, the edges, the add-card toolbar (top left), the Citations control (top right, from S19-D1 and S19-D2), the canvas notices under it and the row-marks legend (bottom left) exactly as they are; draw them around the new cards so the cards are seen in place.

## 1. Objective

A researcher types Observations straight into a Subject card. They click **Add property** on a card; the row becomes a type-ahead property picker; Enter picks the property; the row shows the property's name and a value field under it; Enter saves the value onto the Citation selected in the Citations control, and a fresh Add property row opens on the same card for the next one. The rhythm is property, Enter, value, Enter. This board designs the card once, as a whole, for every state Spike 19 adds: the card at rest (painted) and the card being typed into (live), its rows in every state, polarity, a row's context menu, keyboard focus, and the bridge card.

**The card's look today is not a requirement.** It was drawn for reading, before typing into it was planned. If a ground-up card makes typing simpler or better, redesign it. Ideally the card at rest and the card being typed into are the same layout, one with painted text and one with live fields in the same places, so nothing jumps when a card goes live. If one layout cannot serve both, draw how the card changes when it goes live.

**What stays.** One card per Subject on the grid, coloured by its kind (Person, Event, Place, Organization: the kind colours are fixed). The header's kind chip, title, type line with ref, and its Edit and Delete icons. Every Observation from every Citation shows on the card together, with no mark saying which Citation backs which row. The Promote footer and, once promoted, the membership row. Edges attach to the card's sides and follow its height.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Subject card | One Person, Event, Place or Organization on the graph. Header: kind chip with the kind's mark, the title (the Subject's label, or its type when it has none), and the type line `PERSON · CPR-2AB91` in mono caps |
| Observation, a "row" | One property and its value, cited from one Citation: `OCCUPATION — Farmer`. A card lists its Subject's Observations from every Citation, in the order they were made |
| Property | What a row records: Name, Birth date, Age, Occupation, Sex, Residence, Can read, Likeness. Each Subject type has a list of Properties bound to it. Properties are made on the Properties page only, never from a card |
| Value kinds | **Typed in the row:** text (Residence: "Hale farm, Ross Twp."), whole number (Age: 42), term, picked from a list (Sex: Male; Occupation: Farmer), yes or no (Can read), picked like a term from Yes and No. **Open a sheet:** name (John Henry Hale), date (abt. 1838), picture (a region drawn on the page). Sheets and the rows that open them are later boards (S19-D4, S19-D5) |
| Term | One of a Property's list of allowed words. A researcher can add a new term from the row; that adds it to the Property's list |
| Negative Observation | "Not a farmer": the source says the value is not so. A row's polarity |
| Conflict | Two or more rows for a Property that takes one value (two Birth dates). Drawn today as an ochre bracket beside the run of rows, with a legend on the canvas: "Conflict — competing values" |
| Selected Citation | Picked in the Citations control at the top right. New rows cite it. One is always selected while the shown Artifact has any: the one last picked there, else the first in the list. Only an Artifact with no Citations leaves a card unable to take a new row |
| Uncited card | A card with no Observations yet. Drawn today paler, with a dashed border and a quiet Add property line |
| Promote | Makes the graph's Subject into a record (a Person, Event, Place or Organization) in the catalog. Once promoted, the footer shows the record's ref and name and opens it; a small Unpromote button sits at its end |
| Bridge card | A connection between two Subject cards (a marriage, a Person's role at an Event). Smaller. Its body is the cited sentence: "John Hale — head of household — 1880 census household". It can carry extra properties (a date on a marriage) |
| One live card | Only one card is typed into at a time. A click anywhere off it closes its open row and throws away what was typed, with no question |
| Keyboard | Return enters the focused card; Tab moves between its parts; Escape goes up a level. Arrows move the focused card on the grid. Tab moves between cards |
| Scale | A graph can hold 110 cards. A busy Person card has 8 to 12 rows |

### 2.1 Copy

| Where | Text | PR |
| --- | --- | --- |
| Add property row | Add property | S19-08 |
| Add property, the shown Artifact has no Citations | Add a Citation to add properties (clicking the row runs New Citation) | S19-08 |
| Add property, the graph has no Artifact | Add property, unavailable; the canvas notice "No artifacts in this evidence graph" (both the app's existing words) | S19-08 |
| Property picker placeholder | Property | S19-08 |
| Property picker, nothing matches | No property matches | S19-08 |
| Value field placeholders | Value (text) · Number (whole number) · Term (term) | S19-08 |
| Yes or no value | the term picker with two options, Yes and No (the app's existing words); nothing chosen until one is picked | S19-08 |
| Term list's last row | New term…, shown whether or not any term matches; it opens the sheet with what was typed | S19-08 |
| New term sheet | Title "New term for {Property}"; field "Term"; buttons Cancel, Add term | S19-08 |
| A row saving (VoiceOver) | Saving | S19-08 |
| Open row, property step (VoiceOver) | Add property to {Subject} (the field's label; VoiceOver adds the role) | S19-08 |
| Value not a whole number | Enter a whole number for the integer value. (the app's existing words) | S19-08 |
| Save failed | the error's own sentence, as the app's other inline saves show it (for example "The catalog is locked by another task. Try again.") | S19-08 |
| Negative checkbox | Negative; help "The record says this is not so" (the composer's existing words) | S19-09 |
| Negative row pill | NOT, in a bordered pill before the value (S19-09, `cd-8`); spoken "Negated" (existing) | S19-09 |
| Row menu | Delete | S19-13 |
| Delete confirm and blocked notice | The Delete Impact recipe's own words: what goes with the Observation (its notes, a portrait it sets) as the engine reports it; a bridge's edge row is refused with its reason | S19-13 |

### 2.2 What this board is not

- **The sheets.** The name, date and structured value sheet (S19-D4), the picture sheet (S19-D5), the Move to Citation sheet and its menu item (S19-D6), the Connect sheet (S19-D7), the keyboard ghost card and Connect picker (S19-21, which reuses the placement preview and the kit picker). Draw where a row opens a sheet, not the sheet.
- **The Citations control.** It is drawn (S19-D1, S19-D2). Draw it only as the cards' surroundings.
- **Making a Property.** The property picker never offers "New property".
- **A mark for which Citation backs a row.** Rows from every Citation read the same.
- **Region focus between the toolbar, the Citations control and the cards.** System focus rings on the floats (S19-19).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S19-08** Add property on the card | CD-1 – CD-17, CD-W1, CD-A1 | Polarity, editing a saved row, sheets, the row menu |
| **S19-09** A negative row | CD-18, CD-19, CD-A2 | |
| **S19-10** Edit a saved row on the card | CD-20 | |
| **S19-13** Delete from a row's context menu | CD-22 | Move to Citation… (S19-D6) |
| **S19-15** Connect onto the selected Citation | CD-23, CD-24 | The Connect sheet (S19-D7) |
| **S19-18** Tab between cards | CD-25 | |
| **S19-20** Arrows move a card | CD-26 | |

---

## 4. Requirements

### 4.1 The card, at rest and live — S19-08

| ID | PR | Requirement |
| --- | --- | --- |
| CD-1 | S19-08 | **One card, at rest and live.** Draw the Subject card at rest (every value painted as text) and the same card live (one row open with fields). Ideally the two are one layout: the live card has its fields where the rest card has its text, and the rows above the open row do not move when it opens. If they cannot match, draw what moves. Only one card is live at a time; the others stay at rest around it. |
| CD-2 | S19-08 | **Width and growth.** Every Subject card has one width, chosen by the board (today 264pt). Names and dates open sheets, so the width needs only suit a text, number, term or yes-or-no row. A card grows downward as rows open or are added; its top and the rows above stay put, and the edges follow its new height. Draw a live card with its edges attached. |
| CD-3 | S19-08 | **Header.** Kind chip with the kind's mark, title (wraps to two lines), type line with ref, Edit and Delete icons. The board may restyle it; it keeps these parts. |
| CD-4 | S19-08 | **A saved row.** The property's name over its value, a value up to two lines, then cut. A picture row shows a small image tile. The row keeps today's pencil (it opens the composer's edit) at its trailing edge; S19-10 removes it (CD-20). The board decides the row's height, rules between rows and the hover look. Draw a card with 8 rows of mixed kinds. |
| CD-5 | S19-08 | **Conflicts, redrawn.** Two rows for a one-value Property are marked as competing, by more than colour, beside the run of rows, matching the canvas legend "Conflict — competing values" (the legend may be redrawn to match). Draw two Birth dates on one card. |
| CD-6 | S19-08 | **Add property.** The last row of a card: a plus and "Add property", one click target across the card's width. A card with no rows yet shows it too. Draw it at rest and hovered. |
| CD-7 | S19-08 | **Add property that cannot open a row.** A Citation is always selected while the shown Artifact has any, so there are two cases. An Artifact with no Citations: Add property reads § 2.1's "Add a Citation…", and clicking the row runs New Citation, as the Citations control's New Citation does. A graph with no Artifact: Add property is unavailable, with today's notice. Each reads differently from a ready Add property by more than colour. |
| CD-8 | S19-08 | **Open row, property step.** The row becomes a type-ahead field, cursor in it, placeholder "Property". Typing opens the kit picker's floating list under the field, off the card (the card does not grow for it): Properties bound to the Subject's type whose values are typed in the row (text, whole number, term, yes or no), those not yet used on this card first, then the used ones, matching letters marked. Name, date and picture Properties are not listed: they join with their sheets in S19-11 and S19-12. With nothing typed no list shows; ↓ opens it. Draw "occ" typed with Occupation highlighted, and a query with no match ("No property matches"). |
| CD-9 | S19-08 | **Open row, value step.** After Enter, the property's name is the row's title, as a saved row shows it, and the value field opens under it with the cursor in it. One frame each: text (Residence), whole number (Age), term (Occupation, the floating list open with "Farmer" highlighted and New term… as its last row), yes or no (Can read, the list open with Yes and No and nothing highlighted). While a card is live, its open row replaces the Add property row: the card shows no Add property until the row closes. |
| CD-10 | S19-08 | **Saving and the fresh row.** After Enter on a value, the row saves (a brief saving state, no spinner overlay on the card) and becomes a saved row; a fresh open row opens under it in its property step, cursor in it. Draw the moment after a save: the new saved row, then the fresh open row. |
| CD-11 | S19-08 | **A row's error.** An Age of "forty" and a failed save, each with § 2.1's words. The open row shows an error mark that is not colour alone (an icon and the message on the row, under the field) and VoiceOver speaks it. The row keeps what was typed. Draw both. |
| CD-12 | S19-08 | **New term.** New term… opens a small sheet over the graph: § 2.1's title, a Term field filled with what was typed in the row, Cancel and Add term (Add term is off while Term is blank). Adding saves the row with the new term and opens a fresh row, as a term picked with Return does (user, 2026-12-18; was: returns to the row's term field with the new term chosen). Draw the sheet over the graph with the live card behind it. |
| CD-13 | S19-08 | **The live card's focus.** The field with the cursor shows the canvas kit's focus ring, outside the field. The live card itself reads as the one being typed into (the board's choice: a ring, a lift, a tint) and differs from a card that is only selected. |
| CD-14 | S19-08 | **Footer while live.** Promote and the membership row stay, or hide or quiet while the card is live, so the open form does not end in an unrelated button: the board's call. Draw it at rest and live. |
| CD-15 | S19-08 | **A long promoted title.** The membership row shows the record's ref and name on one line today, and the canvas has no hover tooltip, so a long name is cut off ("St. Mary's Roman Catholic Church of the Immaculate Conception, Chillicothe"). The board decides how a long title fits (two lines, a smaller size, or a cut that keeps the start and end). |
| CD-16 | S19-08 | **Uncited and empty.** A card with no rows yet, with Add property ready, and on an Artifact with no Citations (CD-7). The board decides whether today's pale, dashed uncited look stays: with a Citation always selected, every card can take a row. |
| CD-17 | S19-08 | **Shadows and colour.** Card shadows fall downward, below the card, in light and dark; the card at rest and the card live show the same colours (today's cached images can drift from the live fields on a wide-colour screen). Draw a live card beside a rest card of the same kind. Draw every frame of § 4.1 in light and dark. |

### 4.2 Polarity — S19-09

| ID | PR | Requirement |
| --- | --- | --- |
| CD-18 | S19-09 | **Polarity on the open row.** A small checkbox on the open row in its value step, labelled § 2.1 "Negative", off by default, reachable by Tab after the value field. Draw it off and on. |
| CD-19 | S19-09 | **A negative saved row.** Reads as negative by more than colour: the NOT tag before the value (as today) or the board's replacement. Draw "NOT Farmer" beside a positive row. |

### 4.3 Editing a saved row — S19-10

| ID | PR | Requirement |
| --- | --- | --- |
| CD-20 | S19-10 | **Double-click a saved row to edit.** Double-clicking a saved row opens it as an open row in its value step, in place, the property as its title, the value filled in and selected; Enter saves, Escape cancels. A single click only selects the card. The row has no pencil. Draw a row open for editing in the middle of a card, the rows below it moved down. |

### 4.4 A row that opens a sheet

Not this board: S19-D4 draws the name and date row under its sheet, S19-D5 the picture row. CD-21 is not used.

### 4.5 A row's context menu — S19-13

| ID | PR | Requirement |
| --- | --- | --- |
| CD-22 | S19-13 | **Right-click a saved row.** The kit's action menu (the look of the Citation menu from S19-07), opened at the pointer, with Delete; Delete runs the Delete Impact recipe. The row shows as targeted while the menu is open. Draw the menu over a row, the confirm, and the blocked notice on a bridge's edge row. |

### 4.6 The bridge card — S19-15

| ID | PR | Requirement |
| --- | --- | --- |
| CD-23 | S19-15 | **The bridge card, redrawn.** In the new card's language, smaller than a Subject card: type line with ref, the cited sentence, its extra property rows, Add property. No Edit icon, no citation pencil and no description (all go). A bridge is always cited, so the uncited bridge no longer occurs. Draw a marriage bridge between two Person cards. |
| CD-24 | S19-15 | **Extra properties on a bridge.** A bridge takes rows through the same open row as a Subject card (CD-8 – CD-11). Draw a marriage with Date typed in its open row's property step. |

### 4.7 Keyboard — S19-18, S19-20

| ID | PR | Requirement |
| --- | --- | --- |
| CD-25 | S19-18 | **A focused card.** With keyboard navigation on, the card Tab has reached shows a focus ring that differs from the selected card's look, and both together. Inside a card (after Return), the focused part (Edit, each saved row, Add property, Delete, Promote or Unpromote, as [feature § 7](../evidence-entry-on-cards.md#7-keyboard-and-voiceover); the header's Edit first, where the card has one (user, 2026-12-17: Return enters the card, so Edit needs a stop)) shows the kit's focus ring. Draw a focused card, a focused and selected card, and a focused row inside a card. |
| CD-26 | S19-20 | **Moving a focused card.** While arrows move the focused card, it shows it is being moved (as a mouse drag does today: lifted, slightly translucent) and its edges follow. Draw one frame mid-move. |

### 4.8 Wide

| ID | PR | Requirement |
| --- | --- | --- |
| CD-W1 | S19-08 | **Wide.** Cards keep their Regular size; the canvas shows more of the graph. Nothing about a card changes at Wide. |

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph | Header band; canvas with the cards, the add-card toolbar, the Citations control and the notices | The same, at the same sizes; more cards in view | Nothing: cards keep their size (rule 3) |

### 4.9 VoiceOver

Write under each state frame what VoiceOver reads. How the cards group for VoiceOver is S19-19's, not this board's.

| ID | PR | Spoken |
| --- | --- | --- |
| CD-A1 | S19-08 | A saved row "Occupation, Farmer"; a conflict row "Birth date, abt. 1838, one of 2 values"; the open row's property step "Add property to John Hale, combo box"; its value step "Residence, text field", "Age, text field", "Occupation, combo box" or "Can read, combo box"; saving "Saving"; an error "Age, forty", then § 2.1's error; Add property on an Artifact with no Citations "Add a Citation to add properties, button" |
| CD-A2 | S19-09 | A negative row "Occupation, Negated, Farmer"; the Negative checkbox "Negative, checkbox" |

---

## 5. Suggested frames

**Data** (invent every record). The Source **1880 census, Hale household** (SRC-4M9TZ), Artifact **Page 23**, Citations `CIT-7K2QM` "Household of John Hale" (selected), `CIT-9PW4D`, `CIT-3XF8N` "Boarder". Cards: **John Henry Hale** (Person, CPR-2AB91; rows Name, Birth date abt. 1838, Birth date 1839 (a conflict), Age 42, Sex Male, Occupation Farmer, Residence "Hale farm, Ross Twp.", Can read Yes, Likeness), **Mary Hale** (Person, two rows), **Thomas Hale** (Person, no rows), **1880 census household** (Event, promoted as EVT-8QD2M "1880 United States Census, Ross Township, Ross County, Ohio, enumeration district 112"), **Ross Township** (Place), the marriage bridge between John and Mary.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `cd-1a` | CD-1 – CD-6, CD-17 | Regular pane 1102 × 900: the Hale graph, John Hale at rest with 9 rows, Thomas Hale empty, the household Event promoted, light |
| `cd-1b` | CD-W1 | Wide pane 2296 × 1440: the same |
| `cd-2` | CD-1, CD-2, CD-8, CD-13 | Regular pane: John Hale live, property step, "occ" typed, the list floating under the field, edges attached |
| `cd-3` | CD-9 | The card alone, four small frames: the value step for Residence, Age, Occupation (term list open, New term… last), Can read |
| `cd-4` | CD-10, CD-11 | The card alone: after a save (new row, fresh open row); Age "forty" error; save failed |
| `cd-5` | CD-12 | Regular pane: the New term sheet over the graph |
| `cd-6` | CD-7, CD-16, CD-14, CD-15 | The card alone: Artifact with no Citations; graph with no Artifact; empty card ready; the footer at rest and live; the long promoted title |
| `cd-7` | CD-17 | Dark: `cd-1a` and `cd-2` in dark |
| `cd-8` | CD-18, CD-19 | S19-09: the Negative checkbox off and on; a negative saved row (the NOT pill) |
| `cd-9` | CD-20 | S19-10: a saved row open for editing mid-card |
| `cd-11` | CD-22 | S19-13: the row menu, the confirm, and the blocked notice on a bridge's edge row |
| `cd-12` | CD-23, CD-24 | S19-15: the marriage bridge at rest and with its open row |
| `cd-13` | CD-25, CD-26 | S19-18, S19-20: focused card, focused and selected, focused row; a card mid-move |

Write the PR id on each frame's label.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Subject card | Snowflake | Rethink | `macos/App/Features/EvidenceGraph/EvidenceSubjectCardLayout.swift`, `EvidenceCardView.swift` | Painted from part layouts (`EvidenceCardPartLayouts.swift`); the live card hosts controls over the same layout. Not a `PVCard`: the canvas paints it |
| Card header | Snowflake | Rethink | `EvidenceCardHeaderLayout` | Kind chip, title, type line, Edit and Delete. Restyle only |
| Saved row | Snowflake | Rethink | `EvidenceCardRowLayout` | Label over value, likeness tile; no pencil (the board); the row is a double-click target (S19-10); a name or date row opens its sheet (S19-11) and a picture row its sheet (S19-12); a bridge's rows open in place (S19-15) |
| Conflict mark | Snowflake | Rethink | `EvidenceCitedPropertyMarks`, `PVPainter.bracket`, `EvidenceGraphRowMarksLegend` | Not a Badge: it spans a run of rows. The legend matches it |
| Add property row | Snowflake | Rethink | `EvidenceCardAddRowLayout` | The unavailable states of CD-7 are this row, not a Callout |
| Property picker | Canvas kit | Ship | `macos/App/Features/GraphCanvas/Kit/GraphCanvasPickerView.swift` | The kit's type-ahead picker and floating list. Not ComboBox: the canvas uses its own controls (working rule) |
| Text and number field | Canvas kit | Extend | `GraphCanvasInputView` | One input for text and whole numbers, in a flat style (no box, no ring, a 1 pt underline); the row draws the focus mark. Not Input |
| Term field | Canvas kit | Extend | `GraphCanvasPickerView` | The same picker; the kit gains a pinned last option the host supplies (New term…), shown after the matches and when none match. Still content-agnostic (kit README, Reuse contract) |
| Yes or no value | Canvas kit | Ship | `GraphCanvasPickerView` | The term picker with Yes and No; no New term… row |
| Negative checkbox | Canvas kit | Extend | `GraphCanvasCheckboxView` (the kit's switch replaced) | A miniature checkbox on the property-name line (S19-09); second call site, the bridge's open row (S19-15, CD-24) |
| Picker list | Canvas kit | Extend | `GraphCanvasPickerListView` | A style the host passes: the drawer's tint, edge line, inset, open top edge and highlight bar |
| Error panel | Canvas kit | New | a floating message panel, as the picker list floats | The error's message under the open row (S19-08); second call sites, a saved row edited inline (S19-10) and the bridge's open row (S19-15) |
| Focus ring | Canvas kit | Ship | `GraphCanvasFocusRing` | Outside its target; the live card's and the focused card's look are the board's |
| Open row (property step, value step, saving, error) | Snowflake | Extend | `EvidenceCardRowLayout` and the live card | The saved row's layout with the kit's fields in it. The error is an icon and the message under the field, painted in the row, not a Callout; saving is a quiet state on the row, no spinner over the card |
| New term sheet | Recipe | Ship | `PVFormDialog` with one `PVInput` | Short create form. One field. The composer's "Add custom term" dialog keeps its words until S19-16 removes it with the composer's authoring; this sheet's words are the app's from then |
| Footer | Snowflake | Rethink | `EvidenceCardFooterLayout` | Promote, the membership row and Unpromote |
| Row menu | Component | Ship | `PVActionMenu`'s look, presented from the canvas at the pointer | Delete only on this board. Not `NSMenu`: it matches the Citation menu (S19-07) |
| Delete confirm | Recipe | Ship | Delete Impact (`DeleteImpactFlow`, `PVDeleteImpact`) | The composer's Observation delete already uses it: notes and a portrait go with it, an edge row is refused |
| Bridge card | Snowflake | Rethink | `EvidenceBridgeCardLayout`, `EvidenceCardView.swift` | Same language as the Subject card, smaller |

**Non-goals.** No kit piece beyond the inventory's. No `PV*` field, combo box or switch on the card: the canvas kit's pieces only. No sheet designs beyond New term. No Citation mark on rows.

---

## 7. Handoff

When the board is agreed: record the frames and the board's decisions on the **Board** line: the card's width, the row's height and rules, the live card's look, the open row in each step, the error and saving look, the footer while live, the long title, the uncited look, the bridge card, and the focused card. Record them here and in [`README.md`](README.md). S19-08's plan copies CD-1 – CD-17, CD-W1, CD-A1, the copy and the inventory, and moves from `Blocked — on board S19-D3` to `Planned`; each later PR's plan copies its own rows from § 3. This brief moves to the spike's design archive when the last PR it gates lands.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
