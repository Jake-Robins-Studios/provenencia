# S20-42 — A history row reads as layered crumbs

**Status:** Landed in #1332 (2026-12-18)
**Spike / slice:** Spike 20 · Batch 22 — History rows read as layered crumbs
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D8](../design/archive/S20-D8-history-rows-layered-crumbs.md), board agreed 2026-12-17
**Board:** the [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), page "History": frames "Back menu open · Regular pane" (`hm-1a`), "Back menu open · Wide pane" (`hm-1b`), "Squeezed row · 560 pt menu" (`hm-2`) and "Cut crumb with tooltip" (`hm-3`); its crumb maximum is 280pt
**Depends on:** S20-D8 (agreed 2026-12-17)
**Blocks:** S20-43
**Branch:** `s20-42-history-rows-layered-crumbs`
**Version bump:** patch — a Mac-only change to how a shipped menu looks ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md) (a key is removed)
**Rules that bind:** —
**Context:** working rules "(Batch 22) …" in [`../deployment-plan.md`](../deployment-plan.md#batch-22--history-rows-read-as-layered-crumbs); [`docs/design-system-layers.md`](../../../design-system-layers.md)
**Planned:** 2026-12-17 against `main` @ `dcd3f9c`
**Landed:** Differs from the plan: T-2's "graph location with no graph id" case is not asserted, since `WorkspaceLocation.init` turns a graph surface with no graph id into the Source page, so the shape cannot be built. Within one water-fill pass the floored crumbs settle first (CON-1), so the line never exceeds `available` when the minimums fit. On a Source page with no ref, the toolbar's crumb now reads the live title (D-2), where it read the carried one.
**Review:** [`S20-42-history-rows-layered-crumbs.review.md`](S20-42-history-rows-layered-crumbs.review.md) — Fits with changes / Ready with changes, 2 rounds, all fixed

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

A row of the Back / Forward menu reads its place as a trail of crumbs, the same crumbs the toolbar's breadcrumb builds, each cut on its own, in a menu up to 800pt wide. A long Source title or person's name no longer hides the graph, the page or the section after it, so rows read apart.

**Why now.** Batch 22 (user, 2026-12-17).

**What stays.** The toolbar's breadcrumb looks as it does (S20-43 changes it). The menu's placement, highlight, keyboard, scrolling and the ref at the right end. Which places a row names; the names it reads, but for a Source page, which now reads its live title.

## 2. User stories

**US-1.** As a researcher, when I open the Back menu after working deep in a Source, I read each row's Source, graph and page apart, so I can jump to the one I mean.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Citations page of graph "Default" on Source "1881 Census" | The row's crumbs are Sources › 1881 Census › Default › Citations; the graph crumb carries the graph icon; only "Citations" is in the leaf style |
| AC-1.2 | The same graph's canvas | Sources › 1881 Census › Default, the graph crumb last, in the leaf style, with its icon |
| AC-1.3 | A Promote page of that graph for `PER-7H2Q` | Sources › 1881 Census › Default › Promote PER-7H2Q |
| AC-1.4 | A Source title of 120 characters and a graph name of 80, on a Citations page | The Source and graph crumbs are each cut with an ellipsis at the maximum crumb width; "Citations" is whole; a pointer on a cut crumb shows its full text |
| AC-1.5 | The same row in a 560pt menu | "Citations" whole; the Source and graph crumbs split what is left evenly |
| AC-1.6 | A Source page row, after the Source is renamed | Sources › the Source's current title, with its ref at the right |
| AC-1.7 | The Sources list row | "Sources" alone, muted, as today |

**US-2.** As a researcher, when I walk a long-named person's sections, I tell their rows apart.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | "Adelaide Wilhelmina Robins-Hartley of Bethnal Green, Spinster" at Timeline, then Family | Two rows: People › Adelaide… › Timeline and People › Adelaide… › Family; the section crumb is never cut |

**US-3.** As a researcher on a wide window, I see more of each name.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A window whose content column has 800pt beside Back | The menu is 800pt wide; on a narrower column it narrows to fit, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| HM-1, HM-W1: menu up to 800pt | STEP-3, AC-3.1 |
| HM-2, HM-3, HM-7: a row draws the location's crumbs; only the last after the section is the leaf | STEP-1, STEP-3, AC-1.1 to AC-1.3, AC-1.6, AC-1.7, AC-2.1 |
| HM-4: the graph crumb's icon | STEP-1, STEP-3, AC-1.1, AC-1.2 |
| HM-5, HM-6: the maximum crumb width and the fair share | STEP-2, STEP-3, AC-1.4, AC-1.5 |
| HM-8: everything else as today | STEP-3, manual check |
| The toolbar's breadcrumb reads the same crumbs, unchanged on screen | STEP-1 |
| `historyRowLabel` and its string go | STEP-4 |

| Out | Home |
| --- | --- |
| The toolbar's breadcrumb showing the graph icon or cutting its crumbs | S20-43 |
| A glyph on `PVBreadcrumbItem` | S20-43 |
| Leaf-first rows, two-line rows | Refused (user, 2026-12-17), Batch 22's rules |
| Icons for a Source crumb or a record crumb | Not planned (brief non-goals) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Crumb builder | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `WorkspaceToolbar.breadcrumbItems(for:names:goTo:)` | Builds the crumbs as `PVBreadcrumbItem`s with closures; the layering lives only here, so the menu cannot read it |
| Menu row label | `macos/App/Features/Workspace/WorkspaceLocationLabels.swift` `historyRowLabel(for:names:)` | Joins Source · leaf · section into one string with `L10n.Conclusions.pageSectionLeaf` |
| Row data | `WorkspaceToolbar.swift` `HistoryJumpMenuHost.rows(_:names:)`, `HistoryJumpRow` (`glyph`, `rootLabel`, `leafLabel`, `refLabel`) | One `leafLabel` string |
| Row view | `WorkspaceToolbar.swift` `HistoryJumpRowLabel` | Glyph, root, `›`, then the leaf as one `Text` cut at its tail |
| Menu width | `WorkspaceToolbar.swift` `HistoryJumpMenuHost.panelWidth` = 600 | Fitted by `PVPopupListPlacement.fittedWidth` (`macos/App/DesignSystem/Components/PopupList/PVPopupList.swift`) |
| Graph icon | `macos/App/DesignSystem/Components/Icon/PVIcon.swift` `PVSymbol.network` | Used by `SourcesTable`, `SourcesListView`, `PromoteView` for a graph |
| Glyphs | `macos/App/DesignSystem/Recipes/Marks/PVMark.swift` `PVGlyph`, `PVGlyphView`; `WorkspaceSection.glyph` | The section's icon |
| String | `macos/App/Platform/L10n.swift` `L10n.Conclusions.pageSectionLeaf` (`conclusions.section.leaf`), `macos/App/Resources/Localizable.xcstrings` | Its only caller is `historyRowLabel` |
| Graph labels | `WorkspaceLocationLabels.swift` `labels(for:names:)`, its `graphSurfaceID` branch | A second statement of how a graph layers; once `historyRowLabel` goes, no production caller reaches it (`breadcrumbItems` returns on the graph path first) |
| Tests | `macos/ProvenenciaTests/WorkspaceToolbarBreadcrumbTests.swift` | Crumb tests through `breadcrumbItems`; `historyRowLabel` strings in `graphHistoryRowsNameTheirSource` and the composer check (lines 231–241); `locationLabelsNameTheGraph`, `locationLabelsFallBackToEvidenceGraph` and `composerAndPromoteLabelsCarryTheSurface` (which also calls `pageSectionLeaf`) test the graph branch |

**Precedent.** `PVWeightedColumns` (`macos/App/DesignSystem/Components/WeightedColumns/PVWeightedColumns.swift`) is a `Layout` whose width rule is a static pure function, `widths(…)`, that `PVWeightedColumnsTests` drives with made-up sizes. Copy that split: the arithmetic static and tested, the `Layout` a thin caller. Do not copy its weighting.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The crumbs are built once, as data, by `WorkspaceLocationLabels.crumbs(for:names:)`; `breadcrumbItems` maps them to `PVBreadcrumbItem`s and the menu maps them to rows (types in Codebase fit). | Working rule "(Batch 22) A history row and the toolbar's breadcrumb read one crumb list"; the menu has no `goTo`. | Building `PVBreadcrumbItem`s for the menu with dummy closures — the menu would depend on actions it never runs. |
| D-2 | A crumb carries `label` and `ref`; only the plain leaf (a Source page, a Property, a field) sets `ref`, and its `label` is the live name where `LocationNames` has a slot (a Source page: `sourceTitle(sourceID:carried: title, names:)`), else the carried title, then `ref`, then `"…"`; a deep location's leaf crumb is never dropped. The toolbar shows `ref ?? label`, the menu `label`. | Each view keeps what it shows today (Batch 22's first rule); the live name per Batch 5's rule. | One label with a mode parameter on the builder. |
| D-3 | The section crumb stays outside the trail: the row draws `location.section.glyph` and the first crumb's label, fixed width, and the trail lays out `crumbs.dropFirst()`. A row with only the section draws it alone, muted. `PVBreadcrumbsLayout`'s header says a caller keeps its root crumb outside the trail. | HM-3, HM-6: the section is never cut. | A "fixed" flag per subview in the layout. |
| D-4 | The width rule is `PVBreadcrumbsLayout`, a design-system `Layout` beside `PVBreadcrumbs`, `init(maxCrumbWidth: CGFloat = PVBreadcrumbsLayout.maxCrumbWidth, spacing: CGFloat = PVSpacing.space3)`, its arithmetic in `static func widths(ideals: [CGFloat], minimums: [CGFloat], maxWidth: CGFloat, available: CGFloat, spacing: CGFloat) -> [CGFloat]`; `available` includes the n−1 gaps. | Working rule "(Batch 22) Each crumb is cut on its own, with a fair share and a cap"; its second user is S20-43. | A row-local `HStack` with `frame(maxWidth:)` per crumb — no fair share, and S20-43 would copy it. |
| D-5 | `widths`: room = `available` − (n−1)·spacing; each crumb's target is `max(minimum, min(ideal, maxWidth))`. If the targets fit the room, use them. If the minimums do not, every crumb is at its minimum. Otherwise the last crumb takes `min(target, room − the others' minimums)`; the others water-fill what is left: repeat over the crumbs not yet settled, with share = what is left ÷ their count, settling each whose target ≤ share at its target and each whose minimum ≥ share at its minimum, until a pass settles none; the rest get the share. | HM-6. | Proportional shrink — a long crumb would still crowd short ones. |
| D-6 | A crumb's ideal is its width at `.unspecified`; its minimum is `min(ideal, width at a proposed width of 0)` (its separator, icon and an ellipsis). A nil or infinite proposed width lays out the targets uncut; a finite one, 0 included, is `available`, as `PVWeightedColumns` treats its proposal. The layout aligns crumbs on their first text baseline. | Today's row aligns on `.firstTextBaseline`; the last crumb's font is larger. | Centre alignment. |
| D-7 | `PVBreadcrumbsLayout.maxCrumbWidth` is a static constant, 280pt, the board's maximum. No test pins it. | HM-5; values chosen once are checked on the board, not by a lasting test (user, 2026-12-02). | — |
| D-8 | A crumb is `PVBreadcrumbLabel`, a kit cell beside the layout: `HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3)` of the separator if given, then the glyph if any (`PVGlyphView`, size 15, the section icon's size) and its `Text` in an inner `HStack(spacing: PVSpacing.space2)` (`lineLimit(1)`, `.truncationMode(.tail)`, `.help` with the full label). Style `.muted`: the root's font and `PVColor.textMuted`; `.leaf`: `PVFont.body(size: PVTypeScale.bodySmall, weight: PVFontWeight.semibold)` (the board's bold; today's leaf is medium) and `PVColor.textPrimary`; the glyph takes its style's text colour, the separator `textFaint`. | HM-3 to HM-5; today's styles; S20-43 is its second caller, adding a link style. | A private menu cell — S20-43 would rebuild it in `PVBreadcrumbs`. |
| D-9 | VoiceOver reads a row as its crumbs and its ref in order: separators and icons are `.accessibilityHidden(true)`, the row's content `.accessibilityElement(children: .combine)`. No new string. | The row is one menu item; the `›` adds nothing spoken. | A new joined accessibility string — it would be a second copy of `historyRowLabel`. |
| D-10 | Only the graph crumb has a glyph, `.symbol(.network)`; the section's icon stays the row's (D-3). | Working rule on the graph icon; S20-43 maps `glyph` with no special case. | The section's glyph on its crumb — the toolbar would have to filter it. |
| D-11 | `labels(for:names:)` loses its graph branch and is read only by `crumbs(for:names:)` for a type or a record; its doc comment and the enum's say the crumbs are the one home. The graph-branch tests move onto `crumbs(for:names:)` (T-2). | One statement of how a graph layers. | Keeping the branch for its tests. |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `LocationCrumb` *(new)*: `id: String`, `label: String`, `ref: String?`, `glyph: PVGlyph?`, `target: WorkspaceLocation?` | type, in `WorkspaceLocationLabels.swift` | `PVBreadcrumbItem` | It holds a closure and lives in the design system; a crumb is workspace data with a target place |
| `WorkspaceLocationLabels.crumbs(for:names:) -> [LocationCrumb]` *(new)* | func | `WorkspaceToolbar.breadcrumbItems` | Its body moves here; `breadcrumbItems` keeps its signature and maps |
| `PVBreadcrumbsLayout` *(new)*, `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbsLayout.swift` | component (`Layout`) | `PVWeightedColumns`, `PVFlowLayout` | Weighted split and wrapping; neither caps a child at its ideal nor favours the last |
| `PVBreadcrumbLabel` *(new)*, `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift` | component (view) | `HistoryJumpRowLabel`'s leaf `Text`; `PVBreadcrumbs`' crumb `Text` | Neither carries a separator, glyph and tooltip as one cell the layout measures; S20-43 is the second caller |
| `PVBreadcrumbsLayoutTests` *(new)*, `macos/ProvenenciaTests/PVBreadcrumbsLayoutTests.swift` | test file | `PVWeightedColumnsTests` | The new width rule's tests |

**Builds on.** `PVWeightedColumns`' static-width pattern; `WorkspaceLocationLabels`.
**Deletes.** `WorkspaceLocationLabels.historyRowLabel(for:names:)`; the `graphSurfaceID` branch of `labels(for:names:)` (D-11); `HistoryJumpRow.leafLabel` and `rootLabel`; `L10n.Conclusions.pageSectionLeaf` and the `conclusions.section.leaf` entry in `Localizable.xcstrings` (its last caller goes); the `historyRowLabel` assertions and `locationLabelsNameTheGraph`, `locationLabelsFallBackToEvidenceGraph`, `composerAndPromoteLabelsCarryTheSurface` in `WorkspaceToolbarBreadcrumbTests` (replaced by T-2).
**Next adds.** S20-43 gives `PVBreadcrumbItem` a glyph from `LocationCrumb.glyph`, draws each crumb with `PVBreadcrumbLabel` (adding a link style) and lays them out with `PVBreadcrumbsLayout`, its root crumb outside the trail. A new place kind adds its crumbs once in `crumbs(for:names:)` and both views read them.

### Reach

None — no new path into existing code: the menu lists the same places and goes to them by index as today.

### Scale

None — a menu lists a few dozen rows of at most four crumbs, read from the session's names as today.

### Edges

- **Assumptions.** `widths` returns one width per crumb, each at least its minimum when the minimums fit, their sum plus spacing at most `available` whenever the minimums fit (T-3).
- **Neighbors.** Targets that fit exactly are kept; one crumb over the cap with room to spare is cut to the cap, not to a share; a single crumb is cut only by the cap or by the room; no crumbs give no widths; a plain leaf with no title and no ref reads `Sources › …` where the menu showed the section alone; a crumb whose minimum is above the share keeps its minimum (T-3).
- **Removed inputs.** A blank Source title or graph name falls back as today (`graphSourceLabel`, `graphLabel`); with no Source title the Source crumb is absent, as in the toolbar (T-1).
- **A place the menu named differently.** A location with `sourceSurface == .graph`, a `sourceId` and no graph id reads "Evidence graph" in the crumbs, as the toolbar does; the menu read its carried title. History restored from before graph ids carries this shape; the toolbar's reading wins (D-1, T-2).
- **Real data / untrusted size.** None — labels come from the session's names, already bounded; the layout's cost is per crumb.

### Schema

None — no catalog change.

### Go core

None —

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Menu panel | `PVContextMenuPanel` | `WorkspaceToolbar.swift` `HistoryJumpMenuPanel` | Unchanged |
| Menu width | constant | `HistoryJumpMenuHost.panelWidth` | 600 → 800 |
| Row | snowflake | `HistoryJumpRowLabel` | `HStack(alignment: .firstTextBaseline)`: section glyph and name as today; then `PVBreadcrumbsLayout` over a `PVBreadcrumbLabel` per crumb after the section (separator `›`, `.leaf` for the last, `.muted` before it), `.frame(maxWidth: .infinity, alignment: .leading)`; then the ref as today |
| Crumb | `PVBreadcrumbLabel` | `DesignSystem/Components/Breadcrumbs/` | D-8; `#Preview` of both styles |
| Width rule | `PVBreadcrumbsLayout` | `DesignSystem/Components/Breadcrumbs/` | D-3 to D-7; header comment names the menu and S20-43 as its users and the root-outside convention; `#Preview` with three long crumbs at 560pt |

Frames: the **Board** line. `hm-1a`/`hm-1b`: the Back menu open at 800pt with eight rows (a Citations page, its graph, a Promote page, another Source's "Default" graph, a person's Timeline and Family, a Source page, "Sources" alone); `hm-2`: one long Citations row at 560pt, "Citations" whole, the Source and graph even; `hm-3`: the tooltip on a cut Source crumb.

States: a row with no crumb after the section draws the section alone; an empty menu does not open (unchanged). Accessibility: D-9.

### Strings

Removed: `L10n.Conclusions.pageSectionLeaf` (`conclusions.section.leaf`). No key added.

## 7. Steps

**STEP-1 — One crumb list.**
Files: `WorkspaceLocationLabels.swift`, `WorkspaceToolbar.swift`, `WorkspaceToolbarBreadcrumbTests.swift`. Skill: `add-workspace-location`.
Do: add `LocationCrumb` and `crumbs(for:names:)`, moving `breadcrumbItems`' body into it (its `isDeep` check and the section-alone branch included) with each closure's place as `target`, the plain leaf's `ref` (D-2) and the graph glyph (D-10). `breadcrumbItems` maps each crumb to `PVBreadcrumbItem(id:label: crumb.ref ?? crumb.label, action: target.map { t in { goTo(t) } })`. Add T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceToolbarBreadcrumbTests` passes with every `breadcrumbItems` test unchanged.

**STEP-2 — The width rule.**
Files: `PVBreadcrumbsLayout.swift` *(new)*, `PVBreadcrumbLabel.swift` *(new)*, `PVBreadcrumbsLayoutTests.swift` *(new)*, `macos/App/DesignSystem/README.md` (the Breadcrumbs row names both and says "the one crumb cut rule; do not write another"). Skills: `add-ui-component`, `add-swift-test`.
Do: the static `widths` (D-5), `PVBreadcrumbLabel` (D-8), then the `Layout` (D-6): `sizeThatFits` reports the widths' sum plus spacing and the tallest crumb; `placeSubviews` proposes each width and aligns first baselines. `maxCrumbWidth` per D-7.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVBreadcrumbsLayoutTests` passes (T-3).

**STEP-3 — The row draws crumbs.**
Files: `WorkspaceToolbar.swift`.
Do: `HistoryJumpRow` holds `crumbs` from `crumbs(for:names:)` in place of `leafLabel` and `rootLabel`, its `glyph` as today; `HistoryJumpRowLabel` as in Design → macOS; `panelWidth` = 800; accessibility per D-9.
Check: build passes; the app's Back menu shows `hm-1a`'s rows (a throwaway capture is fine; commit none).

**STEP-4 — Delete the joined label.**
Files: `WorkspaceLocationLabels.swift`, `L10n.swift`, `Localizable.xcstrings`, `WorkspaceToolbarBreadcrumbTests.swift`. Skill: `add-localized-string`.
Do: remove the Deletes, D-11's graph branch of `labels(for:names:)` with them; T-2 replaces the tests they name.
Check: `rg -n "historyRowLabel|pageSectionLeaf|conclusions.section.leaf" macos .agents .cursor docs/*.md` prints nothing (spike records under `docs/deployment-plan/` keep the names); `scripts/lint.sh` prints `lint: PASS`.

**STEP-5 — Docs.**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S20-D8-history-rows-layered-crumbs.md` → `design/archive/`, `design/README.md`.
Do: per the Definition of done; one line in `.agents/skills/add-workspace-location/SKILL.md` § 5 (or the section naming `WorkspaceLocationLabels`): a new place's crumbs are added once in `WorkspaceLocationLabels.crumbs(for:names:)`, which the breadcrumb and the Back menu both read.
Check: links resolve (`python3 scripts/check-plan-docs.py` on the moved brief and this plan).

Commits: one per behavior; the subject a full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceToolbarBreadcrumbTests` `crumbsCarryGlyphsTargetsAndRefs` *(new)* | Composer location on S1/G1 with names → labels [Sources, 1881 Census, Default, Citations], glyphs [nil, nil, `.symbol(.network)`, nil], targets non-nil except the last; a Source page → last crumb `label` = the live title ("1881 Census" over a carried "Census 1881"), `ref` = `SRC-1`; no Source title → no Source crumb; a Property location with no title and no ref → last crumb `…` | D-1, D-2, D-10, AC-1.1, AC-1.6 |
| T-2 | Swift | `WorkspaceToolbarBreadcrumbTests` `graphHistoryRowsNameTheirSource` (rewritten; absorbs the three `locationLabels…`/`composerAndPromote…` tests) | The same locations as today → crumb labels per row: canvas, composer, Promote (one ref, Promote all), carried titles with no names ("Evidence graph" fallback), a graph location with no graph id → [Sources, Evidence graph], a person with Family → [People, Jane Doe, Family] | AC-1.2, AC-1.3, AC-2.1, D-11 |
| T-3 | Swift | `PVBreadcrumbsLayoutTests` *(new)*, table-driven | Max 280, spacing 0, every minimum 20 unless named. Fits: [100, 50, 80] in 400 → as given. Exact: [100, 100] in 200 → [100, 100]. Cap: [400, 50] in 1000 → [280, 50]. One: [400] in 200 → [200]. None: [] → []. Squeeze: [400, 400, 70] in 400 → [165, 165, 70]. Short keeps: [60, 400, 400, 70] in 400 → [60, 135, 135, 70]. Last reduced: [100, 100, 300] in 200 → [20, 20, 160]. Minimum holds: [300, 300, 50], minimums [20, 120, 20], in 250 → [80, 120, 50]. Floor: [100, 100, 100] in 50 → [20, 20, 20]. Spacing 8: [100, 100] in 150 → [42, 100]. Invariants per Edges for every case | D-5, AC-1.4, AC-1.5 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `WorkspaceToolbarBreadcrumbTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Make a Source titled "Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837" with a graph named "Baptisms, page 214: Ada Robins and her three younger siblings", and a Person titled "Adelaide Wilhelmina Robins-Hartley of Bethnal Green, Spinster".

1. Open the Sources list, the Source page, its graph, its Citations page; then the Person at Timeline, then Family. Long-press Back: the rows match `hm-1a` (AC-1.1, AC-1.2, AC-1.6, AC-1.7, AC-2.1), the menu is 800pt, and the toolbar's breadcrumb looks as it did before this PR.
2. Rest the pointer on the cut Source crumb: its full title shows (AC-1.4).
3. Narrow the window until the menu is about 560pt: "Citations" stays whole and the two long crumbs are cut evenly (AC-1.5, AC-3.1).
4. Open a graph's Promote page and check its row (AC-1.3). With VoiceOver, move through the menu: each row reads its crumbs and ref in order.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A `Text` at a proposed width of 0 reports 0 or its full width | D-6 takes `min(ideal, measured)`; the stop condition below covers a cell that does not cut |
| A `Layout` inside `PVContextMenuItem` reports a width the menu panel grows to | `sizeThatFits` with an unspecified width reports the capped sum; the row's `.frame(maxWidth: .infinity)` takes the panel's width |
| Baselines differ between the 13pt and 14pt fonts | D-6 aligns on the first baseline |

**Stop and report if:**

- `breadcrumbItems` no longer has the shape §4 says, or S19-25 has changed it.
- An existing `WorkspaceToolbarBreadcrumbTests` crumb test fails after STEP-1.
- The agreed board draws something HM-1 to HM-8 do not say, or changes the toolbar's breadcrumb.
- A `PVBreadcrumbLabel` does not cut at the proposed width (it grows past it), or its width at 0 is 0.

## 12. Open questions

None.

## 13. PR

**Title:** S20-42 — A history row reads as layered crumbs
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-42-history-rows-layered-crumbs.md`.
