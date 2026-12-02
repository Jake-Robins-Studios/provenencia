# S17-D1 — Four kind colors

**Kind:** Claude Design board (**rethink** of the three kind color sets: replace the person, event and place colors on every frame that draws them, and add organization's set. Layout, components and copy stay)
**Spike:** Provenencia Spike 17, slice 2
**View:** the kind colors as the Evidence graph, the Properties page and the Promote page draw them
**Implements later as:** PR **S17-03**
**Board:** agreed 2026-12-02; landed in S17-03 [#1098](https://github.com/Jake-Robins-Studios/provenencia/pull/1098) — design system https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe; views: Evidence graph https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, Promote https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj, Properties https://claude.ai/artifact/XRS4WQDZbaDa7jAzVKYQdc
**Review:** with the plan, in [`../../prs/S17-03-four-kind-colors.review.md`](../../prs/S17-03-four-kind-colors.review.md)
**Depends on:** S17-02 (landed #1085): each primary kind's five colors are one design-system set keyed by its type key, and the engine sends no color
**Related:** working rule "Four kind colors are drawn as a set" in [`../deployment-plan.md`](../../deployment-plan.md#kinds-and-vocabulary); bar outcome 1; [`../organizations.md`](../../organizations.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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

This brief is a **rethink of colors only**: recolor the existing Evidence graph, Properties and Promote frames in place with the new sets, and throw away the old person, event and place values. Do not move, resize or re-copy anything. If the board has no frame of one of these views, draw it as § 2 describes it today, in the new colors.

## 1. Objective

Every Conclusion kind has its own color on an Evidence graph: the card's wash, border, label chip, footer band and ink, and the edges that leave it. Today person (iron gall) and place (verdigris) read as the same blue-green, and under tritanopia their inks are almost one color. Spike 17 adds a fourth kind, the organization, so this board draws four color sets together, chosen as a set, that stay apart for researchers with the three common color-vision deficiencies. The sets become design-system tokens.

**What stays.** Every layout, size, component, mark and word on these views. Neutral chrome: an uncited card's dashed neutral shell, the Source strip and the muted bridge strips on Properties, the app accent (selection border, focus ring) and the graph's selection halo. How bridges are colored: an edge fades from its primary kind's ink to neutral.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| The kinds | **Person**, **event**, **place**, and **organization** (a household, a regiment, a church, a company). Organization cards arrive with S17-D2; this board draws organization's set as a swatch only (§ 5) |
| The five roles | **Ink**: the kind's mark, the chip's label text, property values on the card, the footer band's ref and title, edges and the Connect rubber band. **Tint**: a cited card's wash and its property rows. **Line**: a cited card's border, the footer hairline, a selected edge's lift. **Chip**: the label chip's fill behind the mark (near-white in light, near-black in dark today). **Band**: the footer band of a promoted card |
| Today's values | Person ink iron 700 `#27495B` / iron 300 `#8FB1C0` (light / dark); event ink copper 700 `#95491C` / copper 300 `#E8AE86`; place ink verdigris 700 `#2B6550` / verdigris 300 `#8CC1AC`. Tints, lines and bands are OKLab mixes of the same family |
| Where kind colors are drawn | Evidence graph: cards (cited, uncited, promoted, selected, connecting), edges and the rubber band, the palette's tools, the create and edit form's kind chip. Properties page: each kind's strip (type name and mark). Promote page: each row's kind tile (line border and mark) |
| What is neutral | An uncited card (dashed `borderDefault` shell, no wash), Source and bridge strips on Properties, any type that is not a primary kind |
| Selection | A selected card's border is the app accent (iron 700 / iron 300) with the `--graph-ring` halo behind it |
| Brand pigments | Seven historical hues in tokens/colors.css: iron gall (primary ink, accent), madder (alarm, deletion), verdigris (confirmation), ochre (inference, highlight), lapis (sources, citations), plum (unions, relationship edges), copper (migration, in progress) |

### 2.1 The color-vision check

For every pair of kinds, in light and in dark, compute CIEDE2000 (ΔE00) between the two kinds' colors of one role, with normal vision and under each simulation. Simulate with Machado, Oliveira and Fernandes (2009) at severity 1.0, applied to linear sRGB:

| Deficiency | Matrix rows |
| --- | --- |
| Protanopia | `[0.152286, 1.052583, -0.204868]`, `[0.114503, 0.786281, 0.099216]`, `[-0.003882, -0.048116, 1.051998]` |
| Deuteranopia | `[0.367322, 0.860646, -0.227968]`, `[0.280085, 0.672501, 0.047413]`, `[-0.011820, 0.042940, 0.968881]` |
| Tritanopia | `[1.255528, -0.076749, -0.178779]`, `[-0.078411, 0.930809, 0.147602]`, `[0.004733, 0.691367, 0.303900]` |

Clamp the result to 0…1, then convert to CIELAB (D65). Contrast is the WCAG 2 ratio of relative luminances.

Today's values for scale: light person vs place ink is ΔE00 8.4 under tritanopia; light event vs place tint is 4.9 under protanopia; light event ink on its band is 4.3:1.

### 2.2 What this board is not

- An organization card, its mark, or membership and organization participation edges (S17-D2).
- A change to any layout, size, copy, mark glyph or component.
- New colors for bridges, Source, the accent, the selection halo, or record-type and value-type inks.
- A theme picker or a high-contrast variant.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-03** | KC-1 – KC-8, KC-W1: the four sets as tokens/colors.css custom properties and their Swift tokens, rechecked once against the § 2.1 floor | Anything in § 2.2; organization's set wired to a kind (S17-04) |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| KC-1 | **Four sets.** Person, event, place and organization each have ink, tint, line, chip and band, in light and in dark: 40 values. Any of the three current sets may be replaced whole. |
| KC-2 | **Apart for every reader.** For each pair of kinds, each appearance, normal vision and each simulation in § 2.1: ink vs ink and line vs line are ΔE00 ≥ 12; tint vs tint and band vs band are ΔE00 ≥ 5. Chip is exempt: it may stay one shared near-white and near-black. A dark band may differ from the dark chip to meet the band floor. If a floor cannot be met with any pigment, stop and ask the user on the board; do not mark the board agreed. |
| KC-3 | **Ink reads.** Each kind's ink has a contrast ratio ≥ 4.5:1 on its own tint, chip and band, in light and in dark (the card draws 10–12.5pt text in ink on each). |
| KC-4 | **From the brand.** Each ink is a step of one of the seven pigment ramps or a mix within one ramp (any lightness); tints, lines and bands are mixes within the ink's family, as today. No kind uses madder (it means alarm and deletion). If no choice from the seven meets KC-2, add one ramp to tokens/colors.css with the same five steps (100, 300, 500, 700, 900) as the others and say why on the board. |
| KC-5 | **Apart from selection and neutral.** A selected card's accent border and halo read as selection, not as a kind: no kind's line equals the accent. An uncited card keeps today's dashed neutral shell, unchanged by this board. |
| KC-6 | **Tokens.** The 40 values are custom properties in the kind block of tokens/colors.css, named as person's, event's and place's are today, with `organization` in place of the kind word for organization's five. A value shared by several roles (one chip for every kind, a dark band equal to the chip) is written once and referenced with `var(--…)`. Old person, event and place values are replaced, not kept. |
| KC-7 | **The proof is on the board.** A table lists ΔE00 for every pair, role, appearance and vision (6 pairs × 4 roles × 2 appearances × 4 visions), and a table lists the 24 contrast ratios of KC-3. Each value below its floor is marked; the agreed board has none. |
| KC-8 | **Recolor in place.** Every Evidence graph, Properties and Promote frame on the board draws the new sets; nothing else on those frames changes. |
| KC-W1 | **Wide.** No arrangement changes. Each view keeps its Regular and Wide frames, recolored; a view that has no Wide frame gets one as its existing Wide rule draws it (the graph canvas shows more cards; Properties and Promote keep their measure and are drawn at Wide in `kc-6b` and `kc-7b`). |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph | Canvas with cards and edges | The same canvas, more cards in view | Nothing: colors only |
| Properties page | As today | As today | Nothing: colors only |
| Promote page | As today | As today | Nothing: colors only |

---

## 5. Suggested frames

**Data** (invent every record). A 1901 census household graph: persons **John Smith**, **Mary Smith**, **Ellen Smith**; event **Residence, 1901**; places **12 Mill Lane, Leeds** and **Leeds**. Bridges: participation (John → Residence), location (Residence → 12 Mill Lane), place relationship (12 Mill Lane → Leeds), relationship (John ↔ Mary). John and 12 Mill Lane are promoted (footer band with ref `PRS-4K2M` and `PLC-9T3D`). Ellen is uncited. Mary is selected.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `kc-1` | KC-1, KC-4, KC-6 | **Swatch sheet.** One specimen per kind, person, event, place, organization, side by side: a 220pt cited card body (tint wash, line border, chip with the kind's mark (organization's chip shows the letters "Aa" in ink: its mark comes with S17-D2), two property rows in ink (Name / John Smith; Date / 1901; Name / Leeds; Name / the Smith household), footer band with a ref and title in ink) and a 120pt edge stroke fading from ink to neutral. Light row and dark row. Label each value with its hex and family |
| `kc-2` | KC-2, KC-7 | The `kc-1` sheet three more times, under protanopia, deuteranopia and tritanopia, labeled. Beside it, the KC-7 ΔE00 table |
| `kc-3` | KC-3, KC-7 | The KC-3 contrast table |
| `kc-4a` | KC-5, KC-8 | Evidence graph, Regular pane 1102 × 900, light: the graph above, the palette's tools along its edge |
| `kc-4b` | KC-W1 | The same graph, Wide pane 2296 × 1440, light |
| `kc-4c` | KC-5, KC-8 | `kc-4a` in dark, with Connect armed from John (rubber band in person ink) |
| `kc-5` | KC-8 | A crop of `kc-4a`'s pane: the graph's create form for a new place: kind chip and type label in place ink |
| `kc-6a` | KC-8 | Properties page, Regular pane 1102 × 900, light and dark, with the seeded subject types: person, event and place strips in their inks; Source and bridge strips neutral and muted as today |
| `kc-6b` | KC-W1 | Properties page, Wide pane 2296 × 1440, light |
| `kc-7a` | KC-8 | Promote page, Regular pane 1102 × 900, light and dark: rows for John Smith, Residence, 1901 and 12 Mill Lane, Leeds, each with its kind tile |
| `kc-7b` | KC-W1 | Promote page, Wide pane 2296 × 1440, light |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Kind color tokens | Component (tokens) | Rethink | tokens/colors.css kind block; `macos/App/DesignSystem/Tokens/PVColor.swift` `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*` | New values; organization's five beside them. The only thing this board changes |
| Kind color set | Component | Ship | `PVColor.swift` `PVKindColorSet`, `PVKindColors` | One set per kind, five roles; unchanged shape |
| Neutral set | Component | Ship | `PVKindColors.neutral` | Uncited shells and non-kind types; unchanged |
| Subject card | Snowflake | Ship | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` | Recolored by its kind's set; no layout change |
| Edges and rubber band | Snowflake | Ship | `EvidenceGraphEdgeLayer.swift` | Ink to neutral, as today |
| Palette tools, create form chip | Snowflake | Ship | `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift` | Kind ink and chip, as today |
| Properties strip | Snowflake | Ship | `macos/App/Features/Catalog/SubjectTypeChrome.swift` `PropertiesTypeChrome` | Kind ink; Source and bridges neutral |
| Promote kind tile | Snowflake | Ship | `macos/App/Features/Promote/PromoteView.swift` `PromoteKindTile` | Line border and ink mark |
| Mark | Recipe | Ship | `PVMark` | Monochrome; takes the kind ink at the call site |

**Non-goals.** No new kit component. No new color role. No per-kind gradient, pattern or shape cue. No organization card.

---

## 7. Handoff

When the board is agreed: record the date on the **Board** line here and in [`README.md`](../README.md), and update the design project's tokens/colors.css with the KC-6 values. S17-03's implementer reads them through the Claude Design link the user gives, transcribes them into `PVColor.swift`, and copies the KC-7 tables into the PR body. S17-03's plan moves from `Blocked — on board S17-D1` to `Planned`. When S17-03 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
