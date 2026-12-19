# S20-43 — The toolbar's breadcrumb cuts each crumb on its own

**Status:** Planned
**Spike / slice:** Spike 20 · Batch 22 — History rows read as layered crumbs
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D9](../design/S20-D9-toolbar-breadcrumb-cut.md), board agreed 2026-12-19
**Board:** the [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), page "Toolbar breadcrumb": board file "Toolbar Breadcrumb", frames "Squeezed trail · Regular pane" (`tb-1a`), "Same trail · Wide pane" (`tb-1b`), "The breadcrumb alone · Regular" (`tb-2`) and "Cut crumb with tooltip" (`tb-3`); the toolbar crumbs are the `toolbar` variant of the board file "Crumbs". Where the board's text says 280pt at Wide, its Wide frame's 640pt wins (user, 2026-12-19)
**Depends on:** S20-42 (landed [#1332](https://github.com/Jake-Robins-Studios/provenencia/pull/1332)), S20-D9 (agreed 2026-12-19)
**Blocks:** —
**Branch:** `s20-43-toolbar-breadcrumb-cut`
**Version bump:** patch — a Mac-only change to how a shipped view looks ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** —
**Context:** working rules "(Batch 22) …" in [`../deployment-plan.md`](../deployment-plan.md#batch-22--history-rows-read-as-layered-crumbs); [`docs/design-system-layers.md`](../../../design-system-layers.md); S20-42's plan and its Landed note, [`S20-42-history-rows-layered-crumbs.md`](S20-42-history-rows-layered-crumbs.md)
**Planned:** 2026-12-19 against `main` @ `0f93218`
**Review:** [`S20-43-toolbar-breadcrumb-cut.review.md`](S20-43-toolbar-breadcrumb-cut.review.md) — Fits / Ready with changes, 2 rounds, all fixed; board calls answered 2026-12-19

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

The toolbar's breadcrumb, beside Back and Forward, cuts each crumb on its own the way the Back menu's rows do since S20-42: a crumb stops at 280pt (640pt on a Wide pane), a squeezed trail shares its room fairly and keeps the page the researcher is on whole, and an Evidence graph's crumb shows the graph icon. Today a long Source title pushes the graph and the page out of the bar first.

**Why now.** Batch 22 (user, 2026-12-17); its second half after S20-42.

**What stays.** The crumbs the breadcrumb names and where each link goes (`WorkspaceLocationLabels.crumbs(for:names:)`, unchanged); the link crumbs' look; the toolbar's layout, Back, Forward and the omnibar; the Back / Forward menu's rows, which now draw their trail through the same view, look as they do. Looks that change on the user's call (2026-12-19): the separator is `›`, not `/`; only a ref is monospaced; the names are 14pt (`bodySmall`), not 13pt.

## 2. User stories

**US-1.** As a researcher deep in a Source with a long title, I read the page I am on in the toolbar, so I know where I am.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The Citations page of graph "Baptisms, page 214: Ada Robins and her three younger siblings" on a Source titled with 120 characters, Regular window (pane 1102pt) | The trail reads Sources › Source › [graph icon] graph › Citations on one line; "Citations" whole; the Source and graph crumbs cut with an ellipsis to about the same width |
| AC-1.2 | The same page, Wide window (pane 2296pt) | The Source title is cut at 640pt; the graph name and "Citations" are whole |
| AC-1.3 | A pointer resting on a cut crumb | Its tooltip shows the full text |
| AC-1.4 | The graph's canvas | The graph is the last crumb, muted, with the graph icon |
| AC-1.5 | A click on the Source crumb, then on the graph crumb of a Citations page | Each goes where it goes today (the Source page; the graph's cards) |

**US-2.** As a researcher, I read short trails as before, with the new separator.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Source page with ref `SRC-0412` | Sources › SRC-0412, the ref monospaced and muted |
| AC-2.2 | An Event page "Fire at York" | Events › Fire at York, the last crumb muted in the app's normal font, 14pt |
| AC-2.3 | The Sources list | "Sources" alone, muted, not a link |
| AC-2.4 | VoiceOver on a Citations page's breadcrumb | It reads each crumb's name, the links as buttons, and no separator or icon |

## 3. Scope

| In | Covered by |
| --- | --- |
| TB-1: the `›` separator | STEP-1, AC-1.1 |
| TB-2: link crumbs in the link style, 14pt | STEP-1, AC-1.5 |
| TB-3: the last crumb muted; monospaced only for a ref | STEP-1, STEP-2, AC-2.1 to AC-2.3 |
| TB-4: the graph crumb's icon | STEP-2, AC-1.1, AC-1.4 |
| TB-5, TB-6: the maximum (280pt, 640pt at Wide) and the fair share | STEP-1, AC-1.1 to AC-1.3 |
| TB-7: a short trail reads as today | AC-2.1 |
| TB-W1: Wide lifts the maximum to 640pt | STEP-2, AC-1.2 |
| One trail view: the Back menu row draws its crumbs through `PVBreadcrumbs`, unchanged on screen | STEP-3, manual check 7 |

| Out | Home |
| --- | --- |
| The Back / Forward menu's look | Landed (S20-42); unchanged |
| The omnibar's width rule, the toolbar's height | Not planned (brief § 2.2) |
| An icon on the section, a Source or a record crumb | Not planned (brief non-goals) |
| A tooltip naming a Source page's title on its ref crumb | Not planned (brief § 2.2) |
| The pointing-hand cursor staying pushed when a hovered link navigates away | Not planned: a pre-existing behavior (D-2) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Breadcrumb | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbs.swift` `PVBreadcrumbs` | One `HStack(spacing: PVSpacing.space3)` of `Text`s with `/` between; a link is a plain `Button` (caption, medium, `textSecondary`, pointing hand on hover); a non-link is `PVFont.mono` caption `textMuted`, whatever it names; nothing caps a crumb, so the first long one crowds the rest |
| Item | same file, `PVBreadcrumbItem` (`id`, `label`, `action`; `Equatable` by a hand-written `==` that nothing calls) | No glyph; no style, so no ref and no leaf |
| Crumb cell | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift` `PVBreadcrumbLabel` | `Style` `.muted`, `.leaf`; `color` reads `style == .leaf`; no link or ref style; one caller, the Back menu row; its header says `.leaf` is "the one the researcher is on", which the toolbar's last crumb is not |
| Width rule | `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbsLayout.swift` `PVBreadcrumbsLayout` | Done and tested (`PVBreadcrumbsLayoutTests`); its header names the toolbar as its "next" user |
| Toolbar | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `WorkspaceToolbar.breadcrumbs`, `breadcrumbItems(for:names:goTo:)` | Maps each `LocationCrumb` to `PVBreadcrumbItem(id:label: ref ?? label, action:)`, dropping `glyph`; applies `.lineLimit(1)` to the trail |
| Crumbs | `macos/App/Features/Workspace/WorkspaceLocationLabels.swift` `LocationCrumb`, `crumbs(for:names:)` | Carry `glyph` (the graph's `.symbol(.network)`) and `ref` (only a plain leaf: a Source page, a field, a Property); unchanged by this PR |
| Menu row | `WorkspaceToolbar.swift` `HistoryJumpRowLabel` | Lays its trail out inline (section `PVBreadcrumbLabel` fixed, then `PVBreadcrumbsLayout`); the toolbar would be a second copy |
| Kit doc | `macos/App/DesignSystem/README.md` Breadcrumbs row | Lists `PVBreadcrumbLabel`'s `.muted` and `.leaf` styles |
| Tests | `macos/ProvenenciaTests/WorkspaceToolbarBreadcrumbTests.swift` | Assert labels and actions of `breadcrumbItems`; nothing reads a glyph or a ref flag |

**Precedent.** `HistoryJumpRowLabel` (S20-42, `f55f7ae`): the section crumb as a `PVBreadcrumbLabel` with `.fixedSize(horizontal: true, vertical: false)`, then `PVBreadcrumbsLayout` over a `PVBreadcrumbLabel` per later crumb with `separator: "›"` and `glyph: crumb.glyph`, the layout under `.frame(maxWidth: .infinity, alignment: .leading)`. That shape moves into `PVBreadcrumbs` (D-4) and the row calls it; the row keeps its section glyph and ref.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PVBreadcrumbLabel.Style` gains `.link(action: () -> Void)` (`PVFont.body(size: PVTypeScale.bodySmall, weight: PVFontWeight.medium)`, `textSecondary`), `.current` (`PVFont.body(size: PVTypeScale.bodySmall)`, `textMuted`) and `.ref` (`PVFont.mono(size: PVTypeScale.caption)`, `textMuted`). `color` and `font` become `switch`es; the type's doc comment says what each of the five is for (`.muted`, `.leaf`: a menu row's crumbs; `.link`, `.current`, `.ref`: the toolbar's). | The board's toolbar crumbs (14pt names, user, 2026-12-19); the closure in the case keeps a link from lacking an action. | A separate `action` property beside a `.link` case — two inputs that must agree. |
| D-2 | A `.link` cell wraps its glyph and text (the inner `HStack`) in a `Button` with `.buttonStyle(.plain)` and the `onHover` `NSCursor.pointingHand.push()`/`pop()` pair moved from `PVBreadcrumbs`; the separator stays outside the button. `.help` stays on the whole cell. | The click target is the crumb, not its `›`; one home for the link look. | The whole cell in a button — a click on `›` would go to the crumb after it. |
| D-3 | `PVBreadcrumbItem` is `Identifiable` only: `id`, `label`, `var glyph: PVGlyph? = nil`, `var style: PVBreadcrumbLabel.Style = .muted`, and a computed `var action: (() -> Void)?` (the `.link` case's closure, else nil); its stored `action`, `Equatable` and `==` go. | One input per crumb, no impossible pair; existing tests read `.action` unchanged. | `isRef: Bool` beside `action` — two inputs that must agree; `LocationCrumb` in the kit — a workspace type in the design system. |
| D-4 | `PVBreadcrumbs` draws `items.first` as a `PVBreadcrumbLabel` fixed at its width, then `PVBreadcrumbsLayout(maxCrumbWidth:)` (`space3`) over the rest, each with `separator: "›"`, under `.frame(maxWidth: .infinity, alignment: .leading)`, as the row does today. Each cell takes `item.label`, `item.glyph` and `item.style`. `PVBreadcrumbs` gains `var maxCrumbWidth: CGFloat = PVBreadcrumbsLayout.maxCrumbWidth` and passes it on. Its outer `HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3)` keeps `.accessibilityElement(children: .contain)`. No items draws nothing. Its and `PVBreadcrumbItem`'s doc comments say it is the one trail view, the root outside the layout. | Working rule "(Batch 22) Each crumb is cut on its own"; one trail view for both. | The toolbar copying the row's layout — two trails to keep in step. |
| D-5 | `HistoryJumpRowLabel` draws `PVBreadcrumbs(items:)` with `.frame(maxWidth: .infinity, alignment: .leading)` in place of its inner `HStack`: an item per crumb (`id`, `label`, `glyph`), `.leaf` for the last when there are two or more, else `.muted`. Its section glyph, ref and `.accessibilityElement(children: .combine)` stay. | One trail view (D-4); the row looks as S20-42 drew it. | — |
| D-6 | `breadcrumbItems` sets `glyph: crumb.glyph`, label `crumb.ref ?? crumb.label` as today, and `style`: a target → `.link(action:)`; else `ref` set → `.ref`; else `.current`. | TB-2, TB-3; `ref` is set only where the toolbar shows it. | `.leaf` for the toolbar's last crumb — it stays muted (TB-3). |
| D-7 | `WorkspaceToolbar.breadcrumbs` drops `.lineLimit(1)`: each cell sets its own. The toolbar's `HStack`, priorities and omnibar widths stay. | One home for the line limit. | — |
| D-9 | `PVBreadcrumbsLayout` gains `static let wideMaxCrumbWidth: CGFloat = 640` beside `maxCrumbWidth`. `WorkspaceToolbar.breadcrumbs` passes `maxCrumbWidth: PVWidthClass(paneWidth: contentWidth) == .wide ? PVBreadcrumbsLayout.wideMaxCrumbWidth : PVBreadcrumbsLayout.maxCrumbWidth`. The Back menu keeps 280pt at both widths. | The board's Wide frame (user, 2026-12-19); `contentWidth` is the pane's width, the measure `pvMeasuresWidthClass()` uses below the toolbar. No test pins 640 (D-8). | Reading `\.pvWidthClass` — it is set in `WorkspaceDestinationHost`, below the toolbar, so the toolbar never sees it. |
| D-8 | No test asserts a style, font, separator or width; the look is the manual check. T-1 asserts the data the toolbar hands the kit. | "No committed look tests" ([`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)); the width rule is already tested. | A snapshot test. |

**Rules this plan bends.** Working rule "(Batch 22) Each crumb is cut on its own, with a fair share and a cap" (a crumb is at most about 45 characters) → the toolbar's crumbs may grow to 640pt on a Wide pane (D-9) → the user accepted it (2026-12-19) → the rule is updated in the map with this PR's plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVBreadcrumbLabel.Style.link(action:)`, `.current`, `.ref` *(new)* | enum cases | `PVBreadcrumbLabel.Style` `.muted`, `.leaf` | Extends it, as S20-42's plan named |
| `PVBreadcrumbItem.glyph`, `.style` *(new)* | properties | `LocationCrumb.glyph`, `.ref` | D-3 |
| `PVBreadcrumbs.maxCrumbWidth`, `PVBreadcrumbsLayout.wideMaxCrumbWidth` *(new)* | property, constant | `PVBreadcrumbsLayout.maxCrumbWidth` | Beside it, one home for the cut widths (D-9) |

**Builds on.** `PVBreadcrumbsLayout` and `PVBreadcrumbLabel` (S20-42); `WorkspaceLocationLabels.crumbs(for:names:)`.
**Deletes.** `PVBreadcrumbs`' inline separator `Text`, its `Button`/`Text` pair per item and its two hard-coded crumb styles (moved into D-1, D-2); `PVBreadcrumbItem`'s stored `action`, `Equatable` and `==`; `HistoryJumpRowLabel`'s inline section label and `PVBreadcrumbsLayout` (D-5); `.lineLimit(1)` in `WorkspaceToolbar.breadcrumbs`; `PVBreadcrumbsLayout`'s header lines naming two callers and telling each to lay out `crumbs.dropFirst()` (its caller is `PVBreadcrumbs`, the one trail view, which keeps the root outside); `HistoryJumpRowLabel`'s doc comment line naming `PVBreadcrumbsLayout` (it names `PVBreadcrumbs`).
**Next adds.** A new place kind adds its crumbs once in `crumbs(for:names:)`; a new icon on a crumb is a `glyph` there, and both views draw it.

### Reach

None — the same crumbs, the same targets, the same navigation call (`WindowDrag.unlessDragging { navigation.go(to:) }`).

### Scale

None — at most five crumbs, laid out once per toolbar layout pass.

### Edges

- **Assumptions.** `PVBreadcrumbsLayout` assumes each subview reports a smaller width at a proposal of 0 than at `.unspecified`; a `.link` cell's plain `Button` over a `lineLimit(1)` `Text` does, as the menu's text does. Checked in the manual check (AC-1.1) and STEP-1's preview.
- **Neighbors.** A section alone (one item) draws the root only, no layout (AC-2.3). A two-crumb trail (`Sources › SRC-0412`) fits whole (AC-2.1). A Source page with no ref shows its title in `.current` (T-1). A menu row of the section alone stays one muted crumb.
- **Too narrow for the minimums.** Every later crumb is at its minimum (separator, icon, ellipsis), as each `Text` truncates to "…" today; the omnibar keeps its `layoutPriority(1)` and 200pt floor. Stop condition below if the omnibar shrinks or the trail overlaps it.
- **Width class.** `contentWidth` starts at 0, so the first layout is Regular (280pt) until the column is measured; a resize across 1600pt switches the cap on the next layout pass, with nothing to keep.
- **Removed inputs / real data / untrusted size.** None — the names come from the session as today.

### Schema

None — no catalog change.

### Go core

None —

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Breadcrumb | `PVBreadcrumbs` | `DesignSystem/Components/Breadcrumbs/PVBreadcrumbs.swift` | D-4; `#Preview`: the short trail and a long Citations trail at 520pt |
| Crumb | `PVBreadcrumbLabel` | `PVBreadcrumbLabel.swift` | D-1, D-2; `#Preview` gains a link and a ref |
| Width rule | `PVBreadcrumbsLayout` | `PVBreadcrumbsLayout.swift` | Unchanged but its header |
| Toolbar | `WorkspaceToolbar` | `Features/Workspace/WorkspaceToolbar.swift` | D-6, D-7 |
| Menu row | `HistoryJumpRowLabel` | same file | D-5; look unchanged |

Frames: the **Board** line. `tb-1a`: a squeezed Citations trail at Regular; `tb-1b`: the same at Wide, a long crumb cut at 640pt; `tb-2`: the graph as last crumb, the ref, a person's section, the section alone; `tb-3`: the tooltip on a cut crumb. If the agreed board differs from the brief's TB-1 to TB-7, stop (below).

States: section alone (AC-2.3); a cut crumb (AC-1.3). Accessibility: AC-2.4; separators and glyphs are hidden as `PVBreadcrumbLabel` already does; each link is a button named by its text.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The kit breadcrumb lays out its crumbs.**
Files: `PVBreadcrumbLabel.swift`, `PVBreadcrumbs.swift`, `PVBreadcrumbsLayout.swift` (header), `WorkspaceToolbar.swift` (`breadcrumbItems` maps to the new item shape, with `.link` for a target and `.current` otherwise, so the tree builds), `macos/App/DesignSystem/README.md` (Breadcrumbs row: the five styles and the two widths; `PVBreadcrumbs` is the one trail view). Skill: `add-ui-component`.
Do: D-1 to D-4; update the three `#Preview`s.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVBreadcrumbsLayoutTests` passes; the `PVBreadcrumbs` preview shows the long trail squeezed, its link crumbs cut and level on one baseline, its last crumb whole. Report it with a throwaway capture (commit none), or as "not run" with the reason.

**STEP-2 — The toolbar hands over glyphs and refs.**
Files: `WorkspaceToolbar.swift`, `PVBreadcrumbsLayout.swift` (`wideMaxCrumbWidth`), `WorkspaceToolbarBreadcrumbTests.swift`. Skill: `add-swift-test`.
Do: D-6, D-7, D-9; T-1.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceToolbarBreadcrumbTests` passes; the app shows `tb-1a` on a long Citations page (a throwaway capture is fine; commit none).

**STEP-3 — The menu row draws its trail through the breadcrumb.**
Files: `WorkspaceToolbar.swift`.
Do: D-5.
Check: build passes; the Back menu matches the board's page "History" (`hm-1a`, `hm-2`) as before (a throwaway capture, or "not run" with the reason).

**STEP-4 — Docs.**
Files: `docs/deployment-plan/spike-20/completed.md` (a paragraph after S20-42's), `docs/deployment-plan/spike-20/deployment-plan.md` (map row), this plan (status, Landed note), `docs/deployment-plan/spike-20/design/S20-D9-toolbar-breadcrumb-cut.md` → `design/archive/`, `docs/deployment-plan/spike-20/design/README.md` (the row moves from Scheduled to Archived); `VERSION`, `core/version.go` and `MARKETING_VERSION` in `macos/Provenencia.xcodeproj` to the next patch after `main`'s `VERSION` (0.99.5 at the planning base gives 0.99.6).
Do: per the Definition of done; the PR number comes from the draft PR `implement-pr` opens.
Check: `python3 scripts/check-plan-docs.py` on this plan and the moved brief reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceToolbarBreadcrumbTests` `crumbItemsCarryTheGraphGlyphAndTheRef` *(new)*, with the suite's `names` fixture and the locations of `evidenceGraphCrumbsNameSourceAndGraph`, `composerCrumbReadsCitations` and `deepLocationHasNavigableSectionAndLeaf` | Graph canvas on src-1/g-1 with `names` → glyphs `[nil, nil, .symbol(.network)]`, the last item's style `.current`; composer on the same → the graph item (index 2) has `.symbol(.network)` and a `.link` style; Source page with ref `SRC-AAAA` → last item label `SRC-AAAA`, style `.ref` (`if case .ref`); the same with no ref and title "Deed" → label "Deed", `.current`; `.conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: "Fire at York")` → last `.current` | D-3, D-6, AC-1.4, AC-2.1, AC-2.2 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `WorkspaceToolbarBreadcrumbTests` (every existing test unchanged) and `PVBreadcrumbsLayoutTests`.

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
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Bar 35. Invent a Source titled "Register of Baptisms, Marriages and Burials of the Parish of St Mary the Virgin, Whitechapel, Middlesex, 1813–1837" (ref shown on its page) with a graph "Baptisms, page 214: Ada Robins and her three younger siblings".

1. At the default window (1366pt, sidebar open), open the graph's Citations page. The trail matches `tb-1a`: `›` separators, the graph icon on its link, "Citations" whole, the Source and graph cut to about the same width (AC-1.1).
2. Rest the pointer on the cut Source crumb: its full title shows (AC-1.3). Click it, then Back, then the graph crumb: each goes as today (AC-1.5); the pointing hand shows over each link.
3. Stretch the window past a 1600pt pane: the Source title is cut at 640pt and the rest are whole (AC-1.2, `tb-1b`); narrow it below 1600pt and the 280pt cut is back.
4. Open the graph's canvas (AC-1.4), the Source page (ref monospaced, AC-2.1), an Event page (normal font, AC-2.2) and the Sources list (AC-2.3), against `tb-2`.
5. Narrow the window to its minimum: the trail and the omnibar do not overlap, and the omnibar is at least 200pt wide.
6. With VoiceOver on, step through the breadcrumb on the Citations page (AC-2.4).
7. Open the Back menu: its rows look as on the board's page "History" (glyphs, muted crumbs, the bold last crumb, the cut), and VoiceOver reads a row as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A plain `Button` inside the layout reports no smaller minimum, so link crumbs never cut | STEP-1's preview and manual check 1 show it before STEP-2 |
| The trail's minimum grows past today's and squeezes the omnibar at a narrow window | Manual check 5 |

**Stop and report if:**

- A link crumb does not cut in the preview (the layout's minimum assumption fails for a `Button`).
- At the minimum window width the omnibar narrows below 200pt or the trail draws under it.
- Any existing `WorkspaceToolbarBreadcrumbTests` case has to change its expected labels or actions.
- The Back menu's row looks or reads differently after STEP-3.

## 12. Open questions

None.

## 13. PR

**Title:** S20-43 — The toolbar's breadcrumb cuts each crumb on its own
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-43-toolbar-breadcrumb-cut.md`.
