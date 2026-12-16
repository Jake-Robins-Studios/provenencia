# S20-D6 — The Place page's Period row and its related places' lines, with as-ofs

**Kind:** Claude Design board (**enhancement** of the Place page's frames: change the Period row and the date line of each related place only; the page, its header, its parent chain, its gallery and its sections' headers are unchanged)
**Spike:** Provenencia Spike 20, Batch 13 — A Place known to exist at a date
**View:** the Place page: its Period row and the Part of, Contains and Succession rows' date lines
**Implements later as:** PR **S20-33**
**Board:** agreed 2026-12-16. The Places Detail board, https://claude.ai/artifact/WTfDyrGRH2PEtXyhY2KJtt (only the user can open it), file "Place Detail", section 5 "S20-D6 · Place page — Period row and related places’ dates, with as-ofs", frames `pp-1a` (Lilienthal, Regular), `pp-1b` (Lilienthal, Wide) and `pp-2` (the Period row alone, five variants)
**Review:** with the plan, in [`../prs/S20-33-place-period-as-ofs.review.md`](../prs/S20-33-place-period-as-ofs.review.md)
**Depends on:** —
**Related:** working rules (Batch 13) in [`../deployment-plan.md`](../deployment-plan.md#batch-13--a-place-known-to-exist-at-a-date), "The Place page shows a period as the Event page shows a dating"; the dating rule in [`structured-date-model.md`](../../../structured-date-model.md); the Event page's Date row (Spike 16, S16-42 and S16-44); [`macos-client-patterns.md` § 9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is an **enhancement**: change the Place page's Period row and its related places' date lines in place. Do not redraw the page, its header or its sections.

## 1. Objective

A researcher can now record that a Place existed on a day, from a record made then: a gazetteer that lists the village in 1850, a directory of 1871. That is an **As of** date, the same Property an Event already has. On the Place page, the Period row reads a Place's start, end and as-of dates the way the Event page's Date row reads an Event's: a span when a start and an end close it, "as of 1850" when only an as-of dates it, and, under the row's lead, the start, each as-of and the end as lines when an as-of dates a side. The related places in Part of, Contains and Succession write their date line the same way, so a predecessor known only as of 1820 reads "as of 1820".

The Period row and the related lines also take the Event Date row's compact date form: `1834–1867` with no spaces round the dash (today `1834 – 1867`), `abt 1810`, `bet 1803 and 1806`.

**What stays.** The row's label "Period", its empty sentence "No period recorded", its provenance control and sheet, the Names row, the parent chain under the title, each related row's title, role line ("Succeeded", "Succeeded by"), chevron and focus ring, the Contains cap and its "more" line, and the page at Wide.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| A Place's period | When it existed: an optional Start date, an optional End date, and now any number of As of dates. A Place with none has no period |
| As of | A day a record shows the place in existence. Not when it began or ended. An as-of bounds a side no start or end closes; a start or an end that an as-of falls outside gives way to it, and that side is open |
| The dating | The engine reads the three together and sends one dating: a span (start–end, or one end), or an as-of dating (an as-of on one side or both). The app words it; it never picks a date itself |
| Period row | Label, lead (the dating in words), and the provenance control. When more than one date field is behind an as-of dating, the lead is followed by lines: the start ("from 1860"), each kept as-of ("as of 1850"), the end ("until 1901"), the role words muted and the date in the row's date style, folded past 20 as the Event Date row folds |
| One field behind a span | A Place with only a start (or only an end) shows that field's own row, relabeled "Period", its value worded "from 1834" (or "until 1867") |
| Related place row | Title; role line for succession; then one muted mono date line. Part of and Contains show when the link holds (the link's own dates, else the overlap of the two places' periods); Succession shows the other place's period |

### 2.1 Copy

| Where | Today | After |
| --- | --- | --- |
| Period row, start and end | "1834 – 1867" | "1834–1867" |
| Period row, start only | "from 1834" | "from 1834" (the start field's own row) |
| Period row, one as-of | not possible | "as of 1850", no lines (the as-of field's own row) |
| Period row, two as-ofs | not possible | "as of 1850–1871" |
| Period row, start 1801 and as-of 1871 | not possible | "from 1801, as of 1871", with lines "from 1801" and "as of 1871" |
| Period row, start 1860 and as-of 1850 | not possible | "as of 1850", with lines "from 1860" and "as of 1850" (the start gives way to the earlier as-of) |
| Period row, as-of 1850 and end 1901 | not possible | "as of 1850, until 1901" |
| Related place, both ends | "1791 – 1841" | "1791–1841" |
| Related place, as-of only | not possible | "as of 1820" |

Every string above exists on the Event page already. No new copy.

### 2.2 What this board is not

- The Places list (it shows no period).
- The Event page, the Person page and the Organization page.
- Any control to add an as-of: it is recorded on an Evidence graph, as any Property.
- Promote: it does not compare two Places by their periods.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S20-33** | PP-1 to PP-6, PP-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| PP-1 | **The Period row's lead is the dating in words**, as the Event Date row's lead: a span "1834–1867", one known end "from 1834" or "until 1867", an as-of dating per § 2.1. |
| PP-2 | **An as-of dating lists its dates.** Under the lead: the start, each kept as-of earliest first, and the end, one line each, the role word muted and the date in the date style; folded past 20 with the Event Date row's "Show more". |
| PP-3 | **One field behind a span is that field's row**, relabeled "Period", its value worded by its role ("from 1834"). |
| PP-4 | **The sheet holds every record behind the row**: start, end and as-of records together, as the Event Date row's sheet does. |
| PP-5 | **A related place's date line is its dating in words**, in the same forms as PP-1, in the row's muted mono caption, for Part of, Contains and Succession alike. |
| PP-6 | **VoiceOver reads what is drawn.** The Period row speaks its label, lead and listed lines as the Event Date row does; a related row speaks title, role and its date line. |
| PP-W1 | **Wide.** As today: the page arranges as it does now at Wide. Nothing moves. |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Place page | As today | As today | Nothing: the Period row and the related lines change their words at both widths |

---

## 5. Suggested frames

**Data** (invent every record): the Place "Lilienthal". Names: Lilienthal. Period: start 1860 (from a parish register), as-ofs 1850 (a gazetteer) and 1871 (a directory). Part of: "Kingdom of Hanover", 1814–1866 (the link's own dates); "Province of Hanover", from 1866. Contains: "Trupe" (undated). Succession: "Lilienthal parish", succeeded, as of 1820 (its only date).

| Frame | View | Width | Shows |
| --- | --- | --- | --- |
| `pp-1a` | Place page | Regular 1102 × 900 | Lilienthal: the Period row's lead "as of 1850–1871" with lines "from 1860", "as of 1850", "as of 1871"; the related rows' lines "1814–1866", "from 1866", none for Trupe, "as of 1820" |
| `pp-1b` | Place page | Wide 2296 × 1440 | The same, as today's Wide page |
| `pp-2` | The Period row alone | — | Five variants, the row only: start and end ("1834–1867"); start only (the field's row, "from 1834"); one as-of ("as of 1850"); start before the as-of ("from 1801, as of 1871" with its two lines); as-of then end ("as of 1850, until 1901" with its two lines) |

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Period row | Feature (row model) | Extend (reads the dating) | `macos/App/Features/Conclusions/ReconciledValueRowModel.swift`, drawn by the Provenance sheet recipe | The same row model and listed lines as the Event Date row; no new row kind |
| Listed role lines | Recipe | Ship | `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceSheetContent.swift` `listed` | The Event Date row's lines, muted role word |
| Date line words | Platform formatter | Ship | `macos/App/Platform/DateRowDisplay.swift` `line(dating:)` | The one wording of a dating |
| Related place row | Snowflake | Ship (its line reads the dating) | `macos/App/Features/Conclusions/PlaceRelationshipRow.swift` | Title, role line, date line, chevron unchanged |
| Place period wording | Snowflake | Remove | `PlacePeriodDisplay` in `PlaceRelationshipRow.swift` | `DateRowDisplay` words every Place date line |
| Section header | Component | Ship | `PVSectionHeader` | Unchanged |

**Non-goals.** No new kit piece, row kind, mark or tooltip. No change outside the Period row and the related rows' date lines.

## 7. Handoff

When the board is agreed: the user writes the board, its page and frames on the **Board** line; S20-33's plan copies them. After S20-33 lands, this brief moves to `spike-20/design/archive/` and `completed.md` records it.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.