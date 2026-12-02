# S17-D2 — Organizations on the Evidence graph

**Kind:** Claude Design board (**enhancement** of the Evidence graph: add the organization card, three marks, two bridge cards, their connect sentences and the refusal toast to the existing frames)
**Spike:** Provenencia Spike 17, slice 3
**View:** the Evidence graph
**Implements later as:** PR **S17-04**
**Board:** agreed 2026-12-02; landed in S17-04 [#1110](https://github.com/Jake-Robins-Studios/provenencia/pull/1110) — design system https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe (the three marks); Evidence graph https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, page "Organizations", frames `og-1` to `og-6`
**Review:** with the plan, in [`../../prs/S17-04-organizations-on-the-graph.review.md`](../../prs/S17-04-organizations-on-the-graph.review.md)
**Depends on:** S17-03 (landed #1098): organization's five color tokens (plum) are in the design system; S17-17 (landed #1094): a kind's copy is one descriptor
**Related:** working rules "Organization is a fourth primary kind, and kinds are data", "The organization has two Properties", "Membership is `organization_membership`", "Organization participation is `organization_participation`", "Bridges borrow a kind's color" in [`../deployment-plan.md`](../../deployment-plan.md#kinds-and-vocabulary); [`../organizations.md`](../../organizations.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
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
This brief is an **enhancement**: add to the existing Evidence graph frames. Every person, event and place card, edge, palette tool and sheet stays as it is.

## 1. Objective

A researcher records the bodies people belonged to on an Evidence graph. A 1901 census household becomes one organization card of type Household. Each person in it connects to it by a Membership, and the household connects by an Organization participation to the residence event at the dwelling's Place. The organization is a fourth primary kind: it has its own color (plum, from S17-D1), its own mark and its own palette tool, and it is drawn with the same card, chip, edge and sheet as the other three.

**What stays.** The card, edge, palette, sheet and toast components; the way a card's header, rows and footer are laid out; the way edges take color; person, event and place copy. Nothing on this board is a new kit component.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Organization | A body people belonged to: a household, a regiment, an employer, a congregation, a club, a school. Two Properties: **Organization name** (text, more than one allowed, as a record gives it) and **Organization type** (a term: Military, Household, Company, Government, Religious, Club or society, School; researchers add their own) |
| Membership | A bridge from a person to an organization. A **Membership role** term (seeded: Member; researchers add their own, such as Sergeant) and the four dates every event has: Date, Start date, End date, As of. A census household member is a Member, as of the census day |
| Organization participation | A bridge from an organization to an event it took part in. No Properties. It is not the person **Participation** bridge, and the copy keeps the two apart |
| What connects | Person ↔ organization (Membership); organization ↔ event (Organization participation). Organization ↔ place is refused: an organization reaches a place through an event, as a person does. Organization ↔ organization is refused (no structure this spike) |
| Card title | A card's header is its working label, else its type label ("Organization"), as every kind's is. Its rows list its Observations by Property label, A to Z, so an organization's rows read Organization name, then Organization type. That row is how the card names its type |
| Card name elsewhere | Where the app names the card (an edge sentence, a footer before the handle loads), it reads the first Organization name, else the working label, else the ref |
| Colors | Organization's five tokens (ink, tint, line, chip, band) are the plum set S17-D1 agreed. A bridge has no color of its own: each spoke takes the ink of the primary card it leaves and fades to neutral, as today. So a Membership's spokes are person blue and organization plum; an Organization participation's are organization plum and event copper. The bridge card is neutral, as every bridge card is |
| Refs | Organization `ORG-…`, Membership `MBR-…`, Organization participation `OPT-…` |
| Marks | The `subject_*` marks are 24 × 24 monochrome strokes (1.5 stroke, round caps and joins, `currentColor`), tinted at the call site. Organization needs one, and so does each new bridge. A bridge mark reads as the two kinds it joins, as Participation's and Location's do |

### 2.1 What this board is not

- The Citation composer. S17-04 words the two bridges there on participation's pattern, with no board (user, 2026-12-02).
- A promoted organization card (S17-07, S17-D3). Promote, the Organization page, the Organizations list, search, Affiliations, the Timeline (S17-07 to S17-13).
- A household-specific card, mark or color. A household is an organization whose type row reads Household.
- A new edge color rule, a colored bridge card, or a type shown in the card header.
- Working labels on Conclusion pages (S17-14).

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S17-04** | OG-1 – OG-8, OG-W1 | Anything in § 2.1 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| OG-1 | **Organization card.** The primary card in organization's set: tint wash, line border, chip with the organization mark in ink, rows in ink, footer band. Cited, uncited (dashed neutral shell), selected and connecting states as the other kinds draw them. Header: working label, else "Organization"; type line "Organization · ORG-…". Rows: Organization name, Organization type |
| OG-2 | **Three marks.** `subject_organization`, `subject_organization_membership`, `subject_organization_participation`, in the existing mark style (§ 2), exported as SVG in the design system's marks with those names. Each reads at 16 and 24pt, and apart from the other ten `subject_*` marks. Accessible names: "Organization subject", "Membership bridge", "Organization participation bridge" |
| OG-3 | **Palette and sheets.** The palette lists Organization after Place: tool "Add organization", hint "Click the grid to place an organization". Create sheet "Add organization", default label "New organization"; edit sheet "Edit organization". The sheet's kind chip uses the organization mark and set |
| OG-4 | **Membership card and edges.** A neutral bridge card with the membership mark, between a person and an organization. Spokes per § 2. Its body is the connect sentence (OG-6); its date Observations (As of 31 Mar 1901) are rows under the sentence, as a place relationship's dates are today. Edit sheet "Edit membership" |
| OG-5 | **Organization participation card and edges.** A neutral bridge card with its mark, between an organization and an event. Spokes per § 2. Body: the connect sentence. Edit sheet "Edit organization participation" |
| OG-6 | **Connect sentences.** Membership, role Member: "Ellen Smith was a member of Smith household"; card phrase "Member of". Any other role: "John Smith belonged to Royal Air Force as sergeant"; phrase "Belonged as sergeant". No role: "John Smith belonged to Royal Air Force"; phrase "Belonged to". Organization participation: "Smith household took part in Residence, 1901"; phrase "Took part in". Role words are lowercased mid-sentence, as today |
| OG-7 | **Refusal.** Connect from an organization to a place (either way) shows the existing toast with the pair's own copy, the same table the Citation composer reads: "An organization and a place have no bridge" / "Bridge Smith household to an event held at 12 Mill Lane, Leeds." Every refused pair now reads its composer wording on the graph too (person and place, two events, and "No bridge joins this pair" for the rest); draw those three as toast variants |
| OG-8 | **Connect armed from an organization.** The rubber band in organization ink, as each kind's is in its own ink |
| OG-W1 | **Wide.** No arrangement change. The canvas shows more cards at Wide, as today |

### 4.1 Wide layout

| View | Regular (pane below 1600 pt) | Wide (pane 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Evidence graph | Canvas with cards and edges, palette along its edge | The same canvas, more cards in view | Nothing |

---

## 5. Suggested frames

**Data** (invent every record). A 1901 census graph: persons **John Smith**, **Mary Smith**, **Ellen Smith**, **Tom Smith**; organization labeled **Smith household**, rows Organization type: Household (no Organization name: the census gives none); event **Residence, 1901**; place **12 Mill Lane, Leeds**. Four Memberships (role Member, As of 31 Mar 1901) from each person to the household; one Organization participation from the household to Residence, 1901; one Location from Residence, 1901 to 12 Mill Lane, Leeds. A second record's card **Royal Air Force** (Organization name Royal Air Force, type Military) with a Membership from John Smith, role Sergeant.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `og-1` | OG-2 | **Mark sheet.** The three new marks beside the eight existing `subject_*` marks, at 16, 24 and 40pt, light and dark, each with its key and accessible name |
| `og-2a` | OG-1, OG-4, OG-5 | Evidence graph, Regular pane 1102 × 900, light: the census graph above |
| `og-2b` | OG-W1 | The same graph, Wide pane 2296 × 1440, light, with the Royal Air Force card and John's Sergeant membership in view as well |
| `og-2c` | OG-1, OG-8 | `og-2a` in dark, the household selected, Connect armed from it (rubber band in organization ink) |
| `og-3` | OG-3 | A crop of `og-2a`: the palette with its four tools, Organization armed (hint showing); beside it the create sheet for a new organization |
| `og-4` | OG-4, OG-5, OG-6 | **Bridge cards.** One section: a cited Membership card for each wording in OG-6 (Member, Sergeant, no role), an uncited Membership card, a cited and an uncited Organization participation card. Beside each, its edit sheet title |
| `og-5` | OG-7 | A crop of `og-2a` with the refusal toast after Connect from Smith household to 12 Mill Lane; beside it the other three toast variants alone |
| `og-6` | OG-1 | **Organization card states.** Cited, uncited and selected, light and dark, as one row per appearance |

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Subject card | Snowflake | Ship | `macos/App/Features/EvidenceGraph/EvidenceCardView.swift` | The organization card is this card in organization's set; its chip is the kit Chip; no new layout |
| Bridge card | Snowflake | Ship | `EvidenceCardView.swift` (bridge arm), `EvidenceBridgeCard.swift` | Neutral, as every bridge card; date rows are its existing property rows |
| Kind color set | Component | Extend | `macos/App/DesignSystem/Tokens/PVColor.swift` `PVKindColorSet` | Gains organization, reading S17-03's plum tokens |
| Mark | Recipe | Extend | `macos/App/DesignSystem/Recipes/Marks/PVMark.swift` `PVMarkKey`; `Resources/Assets.xcassets/Marks` | Three new `subject_*` marks; no new mark family |
| Edges and rubber band | Snowflake | Ship | `EvidenceGraphEdgeLayer.swift` | Endpoint ink to neutral, unchanged |
| Create and edit sheet | Component | Ship | FormDialog in `EvidenceGraphView.swift` | A kind's chip and title come from its kind copy; a bridge's edit title from its bridge descriptor (S17-18) |
| Connect sentence | Snowflake | Extend | `macos/App/Features/Catalog/Connect/ConnectionSentenceRegistry.swift`, the S17-18 bridge descriptor | Two bridge entries and one Member sentence |
| Refusal | Component | Ship | Toast | New body copy only |
| Palette tool | Snowflake | Ship | `EvidenceGraphPalette.swift` (IconButton per kind) | One more tool, from the kind list |

**Non-goals.** No new kit component. No household-specific chrome. No colored bridge card. No type in the card header. No new edge rule.

---

## 7. Handoff

When the board is agreed: record the date and the design-system and Evidence graph artifact links on the **Board** line here, in [`README.md`](../README.md), and on S17-04's plan. The design system holds the three mark SVGs under their keys. S17-04's implementer opens the links, exports the three SVGs, and builds against `og-1` to `og-6`. S17-04's plan moves from `Blocked — on board S17-D2` to `Planned`. When S17-04 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.