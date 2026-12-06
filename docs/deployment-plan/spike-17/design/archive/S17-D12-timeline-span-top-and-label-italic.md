# S17-D12 — Person page Timeline: a span's row at its start, a research label in italic, a via row's members

**Kind:** Claude Design board (**enhancement** of the Person board's Timeline frames: where a dated span's row sits against the lifeline, and the display face's italic, which a research label in the Timeline's row title and the page header both need. The switcher, the lifeline's marks, the via links, the folds and every other part of the row stay as they are)
**Spike:** Provenencia Spike 17, slice 5
**View:** the Person page, Timeline section
**Implements later as:** PR **S17-12** (a user round after hand-off on [#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176); user, 2026-12-06). Landed in S17-12 [#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176)
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Timeline`, frames `tv-1a`, `tv-2` (TS-5 members, TS-1 spans), `tv-4` (TS-1 – TS-3), `tv-5` (TS-4), agreed 2026-12-06
**Review:** [`S17-D12-timeline-span-top-and-label-italic.review.md`](S17-D12-timeline-span-top-and-label-italic.review.md)
**Depends on:** S17-D7 (archived): the Timeline frames `tv-1a`, `tv-1b`, `tv-2`, `tv-3` this board extends
**Related:** [`S17-D7`](S17-D7-timeline-via-organization.md); [`S17-D9`](S17-D9-working-label-editor.md) (the research label); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This board is an **enhancement**: change the Person page's existing Timeline frames in place. Do not start a second Person page or a second Timeline, and do not change the header, the switcher, the lifeline's marks or the other sections.

## 1. Objective

Three small changes to how the Timeline reads.

1. **A span's row sits at its start.** An event that covers a range of years (a war, a residence, a term of service) draws a bar on the lifeline from its first year to its last. Today its row is tethered to the middle of the bar, so a long span's row lands well down the range, near the years of later events. The row belongs where the event begins: tethered to the top of its bar, beside the year it started.
2. **A research label reads as a label.** An event with no name of its own can be titled by its research label ("the Smith household's move to Leeds"). In lists, menus and cards a label is set in italic so it is not mistaken for a recorded name. The Timeline's row title and the page header are set in the display face, Newsreader, which ships no italic, so a label there reads upright. The display face gains its italic, and a label in either place reads italic.
3. **A via row shows the organization's members.** A household's residence names the household, not each person in it. On a member's Timeline that row (reached via the household) shows no other people today, though S17-D7's `tv-1a` drew John and Anne Smith's cards on it. The row should show the organization's other members at the time as people on the row, exactly as a direct event shows its other participants (user, 2026-12-06).

**What stays.** The order of the rows (earliest start first, as today), the bars, dots and caps on the lifeline, the row anatomy (age flag, picture, title, date and place line, via links, people at the right), the folds and the undated group. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Span | An event whose dating covers more than one day: "1914–1918", "1901 to 1911". The lifeline draws it as a bar from its first year to its last |
| Open side | A span with one side unknown: "from 1939", "until 1945". Its bar fades out on the open side. A span open on both sides has no start to sit at |
| Point | Where the tether from the lifeline to the row's age flag leaves the line. Today: a dot or cap at its y; a closed bar (or one open at both ends) at its middle; a bar open at one end 8pt in from its known end |
| Members on a via row | An organization's member at the event is a person whose membership in it has a window (its dates, open sides closed by their birth and death: S17-12's membership window) that overlaps the event's days, the same rule that put the event on this person's Timeline. The person whose Timeline it is never appears as their own card. A member who also took part directly keeps their direct roles |
| A member's card | The same person card the row draws for any other participant: picture, name, life years. Where a direct participant's card names their role on the event ("Witness"), a member's card names their role in the organization when the membership records one ("Daughter", "Lodger"), else no role line |
| Many members | A regiment can have hundreds of members at a battle. The row's existing people fold ("Show N more") covers them, as it does a large direct event |
| Year or month alone | A date known only to its year ("1905") or month is a closed bar too: the days it could be. It moves to its top with every closed bar |
| Row order | The engine orders rows by their earliest start, undated last. This board does not change the order; it changes only where on the bar each row's tether leaves |
| Crowding | Rows never overlap. When several events start close together, each row is pushed below the one before it, and the tether bends to reach it. That stays |
| Title sources | An event's title is its name (from the naming rules), else its research label, else its ref. Name plain, label italic, ref mono |
| Faces | Row titles in lists are Spectral, which ships an italic: a label there is italic. The Timeline's row title (heading size) and the page header (display size) are Newsreader medium, which ships no italic: a label there reads upright today (user, 2026-12-06). An italicized run inside a name (a former surname) at those sizes is upright for the same reason |

### 2.1 What this board is not

- A change to the order of the rows, or to which events are on the Timeline.
- A change to the bars, dots, caps or year ticks on the lifeline.
- Italic anywhere outside the display face (lists, menus and cards already draw a label italic).
- The via link's title (S17-D7: it already draws a label italic).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-12** (user round) | TS-1 – TS-5, TS-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| TS-1 | **A closed span's row at its start.** The tether of a row whose mark is a closed bar leaves the top of its bar (its first day), and the row sits beside it, not beside the bar's middle. This holds for every closed bar, a single year ("1905") or month included |
| TS-2 | **An open span.** A span open at its end ("from 1939") is tethered at its known start, 8pt into the bar, as today. A span open at its start ("until 1945") keeps its tether 8pt in from its known end: it has no start to sit at. A span open on both sides keeps its tether at its middle |
| TS-3 | **Crowding.** When the row before a span's row reaches below the span's start, the span's row sits just under it and its tether bends up to the top of the bar, as tethers bend today |
| TS-4 | **A label in italic.** A row titled by its research label draws that title in the display face's italic, at the row title's size and weight (Newsreader medium italic); a name stays upright, a ref stays mono. The page header, which uses the same face, draws a label in italic too. VoiceOver reads it as today |
| TS-5 | **A via row's people.** A row reached through an organization lists, beside the event's own other participants, every other member of that organization whose membership window overlaps the event, as the same person cards in the same place, ordered as the row orders participants today (direct participants first, by role, then members). Each member card names the membership's role, if any. A row reached through two organizations lists the members of both, each person once. The fold and "Show N more" apply as today |
| TS-W1 | **Wide.** The Timeline keeps its Wide arrangement. Nothing moves; the tether and the italic title are the same at both widths |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Person page, Timeline | Lifeline, rows tethered to a span's start, label titles italic | The same, with the people's cards in their three-column grid | Nothing moves (the change is on the line and the title, which have no more to show) |

---

## 5. Suggested frames

Draw the pane only; no app sidebar. Change the existing Timeline frames of the Person board in place.

| Frame | Shows |
| --- | --- |
| `tv-1a`, `tv-1b`, `tv-2`, `tv-3` | Keep S17-D7's content (Mary Smith's household via row; John Smith's Royal Air Force via rows; the via link's states). Redraw the Residence (1911), First World War (1914–1918) and Second World War (1939–1945) rows tethered at the top of their bars, and any year-only birth at the top of its bar. "the Smith household" in the via links stays italic as drawn |
| `tv-1a` (TS-5) | Mary Smith's Timeline: the 1911 residence via the Smith household shows John Smith ("Head") and Anne Smith ("Wife") as person cards at the right, as S17-D7 already drew it; Mary is not among them |
| `tv-4` | Regular, 1102 × 900: John Smith, born 1895 (a year alone, tethered at the top of its bar), died 1970. Rows: "Residence, Leeds" (1920–1955, closed, at 1920); "Employment, Leeds Mill" (1921–1950, closed; its row pushed under the residence's, its tether bending up to 1921); "Service, Royal Air Force" (from 1939, open end, 8pt into its bar); "Lodging, York" (until 1945, open start, 8pt in from 1945); "Membership, Leeds Choral Society" (after 1925 and before 1960, both sides open, at its middle). One lifeline, the same scale as `tv-2` (John's Timeline in S17-D7). No Wide frame: TS-W1, nothing moves at Wide, and `tv-1b` already shows the Wide arrangement |
| `tv-5` | The row title alone at the Timeline's heading size, three rows: a name ("Marriage of John Smith and Anne Ward"), a research label in italic ("the Smith household's move to Leeds"), a ref in mono (`EVT-7KQ2M`); and the Event page's header for that event, its title at the header's display size, with the same label in italic. No Wide frame, for the same reason as `tv-4` |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Lifeline mark and its tether point | Snowflake | Extend | `PersonTimelineLifeline.Mark.pointY` in `macos/App/Features/Conclusions/PersonTimelineLifeline.swift` | The one owner of the point. A closed bar moves from its middle to its top (TS-1); a bar open at both ends stays at its middle, so the two cases split; the 8pt open-end inset gets a name (TS-2) |
| Row placement | Snowflake | Ship | `PersonTimelinePlacement` | Places each row as near its point as the rows before allow; unchanged, it reads the new point |
| Tether | Snowflake | Ship | `PersonTimelineTethers` | Unchanged; bends from the point to the row's flag |
| Display face | Token | Extend | `macos/App/Resources/Fonts/Newsreader-500-Italic.ttf` *(new)* (the static weight-500 italic from Google Fonts, as the README's § Fonts says to fetch; not the variable font); `macos/App/DesignSystem/README.md` § Fonts | An italic is a font-file fact: `PVFontRegistration` registers every `.ttf` in the folder, and `font.italic()` then resolves to it, as Spectral's italic files do. The README's "regular only" for Newsreader is corrected. Add an `italic:` parameter to `PVFont.display` / `nsDisplay` only if the rendering test shows `font.italic()` still upright with the file registered |
| Row title | Component | Ship | `PVTitleText` (`.heading`, `.display`), `italicizingEmphasis` | Unchanged: its `.label` case and an italicized run already ask for `font.italic()`; they draw italic once the face exists |
| Event row | Snowflake | Ship | `PersonTimelineEventRow` in `PersonTimelineSection.swift` | Unchanged; a via row's members arrive as participants |
| Person card | Recipe | Ship | the row's existing participant card | A member is drawn by the same card; its role line carries the membership role (TS-5). No new card, no "member" badge |

**Non-goals.** No new kit component. No new mark shape. No change to row order. No second title style for the Timeline.

---

## 7. Handoff

When the board is agreed: the Board line here and [`README.md`](../README.md) record it, and the S17-12 ship log opens a user round that carries TS-1 – TS-4 and TS-W1 to the PR. When S17-12 lands, this brief moves to the spike's design archive.

For the builder (not for Claude Design):
- **Point.** `PersonTimelineLifelineTests`' closed-bar check (a closed bar's point at its middle) moves to its top; "a year is a bar" and the open-start and both-open checks stay. The target check (`targets.last { $0.mark.hit.contains(mark.pointY) }`) must still pass: a bar's `hit` reaches 6pt past its top. `PersonTimelinePlacementTests` read `pointY` rather than hard-coding a middle, so none of their assertions is expected to change; a failure there is a defect in the change, not a value to update. Add a TS-3 test: two closed spans a year apart, the second row's top at or below the first row's bottom, its anchor still at the second bar's top.
- **Members (TS-5).** Engine work in `core/database/persondetail` `PersonEvents`: a `MembersOfOrganization` hop (`hops.OrganizationsOfMember.Reverse()` in `core/hops/hops.go`), each member's window through the one window function `membershipWindow` (`core/database/persondetail/window.go`), overlap with the event's days as `orgEvents` already tests it. Members join the row's participants with the membership role; the person themself and duplicates are dropped. The query count still grows per organization and per `sqlbatch.Size` batch, never per event or per member (AC-3.2's rule).
- **Italic.** In `TextEmphasisRenderingTests`, beside `anEmphasizedRunInACompactCardTitleDrawsItalic`: the same string as `.label` and as `.name` draws differently at `.heading` and at `.display`; a `.name` with an emphasized run draws differently from the plain `.name` at `.heading`. And `NSFontDescriptor` for family Newsreader, weight medium, italic trait resolves to the bundled italic face, not a synthesized slant.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
