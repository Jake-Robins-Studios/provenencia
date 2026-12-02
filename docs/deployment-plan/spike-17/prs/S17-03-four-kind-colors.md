# S17-03 — Four kind colors

**Status:** Blocked — on board S17-D1
**Spike / slice:** Spike 17 · Slice 2 — Kind colors
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D1](../design/S17-D1-four-kind-colors.md), board not agreed yet
**Board:** a Claude Design link the user gives the implementer, who runs locally and opens it in Claude Design; the values are the kind block of the design project's tokens/colors.css, the ΔE00 and contrast tables are on the board (KC-7)
**Depends on:** S17-02 (landed [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085)), S17-D1
**Blocks:** S17-04
**Branch:** `s17-03-four-kind-colors`
**Version bump:** patch — new colors on existing views, no feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** working rule "Four kind colors are drawn as a set" ([map](../deployment-plan.md#kinds-and-vocabulary)); bar outcome 1; kit [`README.md`](../../../../macos/App/DesignSystem/README.md) § Provenance and § Token file map
**Planned:** 2026-12-02 against `main` @ `1837042`
**Review:** [`S17-03-four-kind-colors.review.md`](S17-03-four-kind-colors.review.md) — Fits — Ready with changes, answered; 2 rounds; M-4 to user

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

Person, event and place cards on an Evidence graph each get a color of their own, chosen with organization's as a set of four on the S17-D1 board. The four stay apart under protanopia, deuteranopia and tritanopia, and their ink stays readable on the card. A Swift test holds every set to that floor, so a later change or a new kind cannot quietly break it. Organization's tokens land now, unused by any kind until S17-04.

**Why now.** S17-04 draws the first organization card. Its color has to be chosen beside the other three, and person and place already read as one blue-green (bar outcome 1).

**What stays.** Every layout, component, mark and string, and the token names: only values change (§3 Out).

## 2. User stories

**US-1.** As a researcher, I tell a person, an event and a place card apart at a glance, also with a color-vision deficiency.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The S17-D1 board's agreed values | Each of the 30 person, event and place token values in `PVColor.swift` equals the board's hex, light and dark |
| AC-1.2 | Every pair of the four kinds, light and dark, normal vision and each simulation | Ink and line ΔE00 ≥ 12; tint and band ΔE00 ≥ 5 (KC-2) |
| AC-1.3 | Each kind's ink, light and dark | Contrast ≥ 4.5:1 on its tint, chip and band (KC-3) |
| AC-1.4 | The old light inks `#27495B` (person) and `#2B6550` (place) under tritanopia | The test helper measures ΔE00 8.4, the brief's figure |
| AC-1.5 | A graph with person, event and place cards in light and dark, and in each macOS color filter | The three cards and their edges read apart (manual check) |

**US-2.** As S17-04, organization's colors are ready and already proven against the others.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `PVColor.subjectOrganization{Ink,Tint,Line,Chip,Band}` | Exist with the board's values and are in the AC-1.2 and AC-1.3 sets |
| AC-2.2 | Type key `organization` | Still draws `PVKindColors.neutral` (no `PVKindColorSet` case) |

## 3. Scope

| In | Covered by |
| --- | --- |
| New person, event and place values; organization's five tokens (KC-1, KC-4, KC-6, KC-8) | STEP-1, AC-1.1, AC-2.1 |
| The color-vision and contrast floor as a Swift test (KC-2, KC-3) | STEP-2, AC-1.2 – AC-1.4 |
| Distance and contrast tables in the PR body (KC-7) | DoD |
| Nothing moves at Wide (KC-W1) | Manual check 2 |
| Docs: kit README, map, brief archive | STEP-3 |

| Out | Home |
| --- | --- |
| `case organization` in `PVKindColorSet`, organization cards and bridges | S17-04 |
| Any layout, copy, mark or component change | not planned |
| The accent and `graphRing`, even when a kind's ink is iron | not planned: KC-5 is the board's call |
| New colors for the accent, `graphRing`, bridges, Source, record or value types | not planned |
| A theme picker or high-contrast variant | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Tokens | `macos/App/DesignSystem/Tokens/PVColor.swift` `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*` (lines 149–173) | Iron, copper, verdigris; light person and place inks are ΔE00 8.4 apart under tritanopia; light event and place ink on band are 4.3:1 and 4.4:1. The `// MARK:` comment names S6-D1 and the old families |
| Ramps | `PVColor.swift` `PVPalette` | Seven pigment ramps, steps 100–900 |
| Sets | `PVColor.swift` `PVKindColorSet`, `PVKindColors`, `PVKindColors.init(typeKey:)` | Three cases; unchanged by this PR |
| Readers | `EvidenceCardView.swift`, `EvidenceGraphEdgeLayer.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `SubjectTypeChrome.swift` `PropertiesTypeChrome.ink`, `PromoteView.swift` `PromoteKindTile` | Read `PVKindColors(typeKey:)`; unchanged |
| Tests | `macos/ProvenenciaTests/KindColorsTests.swift` `everyPrimaryKindHasASet`, `eachKindResolvesItsStatics`, `typeKeysWithoutASetAreNeutral`; `ColorFixtures.swift` `colorKey` | Equality only; no distance or contrast check |
| Kit doc | `macos/App/DesignSystem/README.md` § Token file map, tokens/colors.css row | Names `PVKindColorSet`; no floor |

**Precedent.** `colorKey` in `ColorFixtures.swift` resolves a token through `PVPainter.color(_:in:)` in sRGB; the new helper resolves the same way. Token transcription follows the kit README: values copied from tokens/colors.css, never invented.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Values come only from the agreed board's tokens/colors.css kind block, through the user's Claude Design link; organization's as five `PVColor.subjectOrganization*` statics beside the others | Kit README: tokens mirror the CSS one to one | Tuning a value in Swift |
| D-2 | A new pigment ramp the board adds (KC-4) goes into `PVPalette` with all five steps; otherwise values are `PVPalette` steps or `PVPalette.hex` literals, as today | Same shape as the existing tokens | — |
| D-3 | The floor is a Swift test on resolved colors: ΔE00 ink and line ≥ 12, tint and band ≥ 5, contrast ≥ 4.5:1 (user, 2026-12-02) | Tests what paints; holds every later set to the same bar | PR-body numbers only |
| D-4 | Each kind's set is one `PVKindColors` static (`person`, `event`, `place`, `organization`) in `PVColor.swift`; `PVKindColorSet.colors` returns them. `drawnTogether` is `PVKindColorSet.allCases.map { ($0.rawValue, $0.colors) } + [("organization", .organization)]` | One construction per kind; a static does not wire the kind (`init(typeKey:)` reads only `PVKindColorSet`) | Building organization's set inside the test |
| D-5 | As the brief's § 2.1: sRGB → linear by the piecewise IEC 61966-2-1 curve; Machado 2009 matrix (severity 1.0; normal is identity); clamp to 0…1; linear sRGB → XYZ by the sRGB D65 matrix; CIELAB with white (0.95047, 1, 1.08883) and ε 216/24389, κ 24389/27; CIEDE2000 with kL = kC = kH = 1. Contrast is WCAG 2 on unsimulated colors. `opaqueSRGB` requires alpha 1 | One math on the board and in the test | Brettel 1997; CIE76 |
| D-6 | The color math lives in a test helper, not the app | Only tests use it | A design-system type |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVColor.subjectOrganizationInk`, `…Tint`, `…Line`, `…Chip`, `…Band` *(new)* | token | `PVColor.subjectPlace*` | Same shape, one per role |
| `macos/ProvenenciaTests/ColorVision.swift` *(new)*: `enum ColorVision: CaseIterable { normal, protanopia, deuteranopia, tritanopia }`, `func deltaE00(_ a: SIMD3<Double>, _ b: SIMD3<Double>, under: ColorVision) -> Double` on sRGB components, which simulates both and calls `func deltaE00(lab a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double`, `func contrastRatio(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double`, all on sRGB components | helper | — | Color-vision math only; resolution stays in `ColorFixtures` |
| `ColorFixtures.swift` `srgba(_:in:) -> SIMD4<Double>` and `opaqueSRGB(_:in:) throws -> SIMD3<Double>` (requires alpha 1) *(new)* | helper | `colorKey` | `colorKey` is rewritten to format `srgba`'s result, unchanged output: one resolver |
| `PVKindColors.person`, `.event`, `.place`, `.organization` *(new)* | static | `PVKindColorSet.colors` switch | The switch arms move here |
| `ColorVisionTests.swift` *(new)* | test | — | Checks the helper against reference values |
| `KindColorsTests.kindsStayApartForEveryReader`, `kindInkReadsOnItsWashChipAndBand`, `private static let drawnTogether: [(name: String, colors: PVKindColors)]` *(new)* | test | `eachKindResolvesItsStatics` | New checks on the same suite |

**Builds on.** `PVKindColorSet` and `PVKindColors(typeKey:)` from S17-02; `colorKey`'s resolution. `add-swift-test` § What to test gains, after the `ArtifactFileFixtures` bullet: "- Colors: resolve a `Color` only through `ColorFixtures` in `macos/ProvenenciaTests/ColorFixtures.swift` (`colorKey` to compare, `srgba` or `opaqueSRGB` for numbers); do not write another resolver."
**Deletes.** The old person, event and place values and the `// MARK:` comment naming S6-D1's families (replaced). No code becomes dead.
**Next adds.** S17-04: `case organization` returning `.organization`, and `drawnTogether` loses its organization entry (a duplicate would measure 0 and fail T-3). A later kind gets a set and is held to the floor by T-3 and T-4 with no test change.

### Reach

None — no new path into existing code: the readers draw the same sets.

### Scale

None — tokens are constants; the tests loop over 6 pairs × 4 roles × 2 appearances × 4 visions.

### Edges

- **Assumptions.** Every reader takes a role from one kind's set; none compares kinds. Every kind role is opaque: `opaqueSRGB` requires it. `PVKindColors.neutral` and the accent are outside the floor (KC-5 is the board's, manual check 3).
- **Neighbors.** `organization` keeps drawing neutral (T-5); bridges keep `textMuted` on Properties (`PropertiesModelTests.typeInkReadsTheKind`, unchanged).
- **Real data.** None — no table or seed drives a rule.
- **Untrusted size.** None — compiled constants.

### Schema

None.

### Go core

None.

### FFI

None.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Kind color tokens | `PVColor.subject*` | `PVColor.swift` | New values (D-1); the `// MARK:` comment names S17-D1 and each kind's family |
| Kind sets | `PVKindColors` statics, `PVKindColorSet.colors` | `PVColor.swift` | D-4; readers in §4 unchanged |

Accessibility: the floor (D-3) is the accessibility change; no label or keyboard change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Transcribe the board's colors**
Files: `macos/App/DesignSystem/Tokens/PVColor.swift`. Skill: `add-ui-component`.
Do: D-1, D-2. Replace the 30 person, event and place values; add organization's five after place's; rewrite the `// MARK:` comment and the band comment to name S17-D1 and each kind's family. Where the board's CSS gives a role as a reference (`var(--…)`, a shared chip, band = chip), write it once as a `PVPalette` constant named from the CSS variable in camelCase (`--subject-chip-light` → `PVPalette.subjectChipLight`), and every `pvDynamic` half that references it uses that constant. Add the four `PVKindColors` statics and make `PVKindColorSet.colors` return them, deleting its switch arms' constructions (D-4).
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/KindColorsTests -only-testing:ProvenenciaTests/PropertiesModelTests` passes. This proves the tokens compile and resolve, not their values: the existing tests compare tokens to themselves.

**STEP-2 — Hold the sets to the floor**
Files: `macos/ProvenenciaTests/ColorFixtures.swift`, `ColorVision.swift` *(new)*, `ColorVisionTests.swift` *(new)*, `KindColorsTests.swift`, `.agents/skills/add-swift-test/SKILL.md`. Skill: `add-swift-test`.
Do: D-3 to D-6; the tests in §8.
Check: the STEP-1 command with `-only-testing:ProvenenciaTests/ColorVisionTests` added passes. When T-3 or T-4 fails, compare each failing token with the board's hex: a transcription slip is fixed in STEP-1's file; a value that matches the board is a Stop condition.

**STEP-3 — Docs**
Files: `macos/App/DesignSystem/README.md` (the tokens/colors.css row gains "four kind sets, held to S17-D1's color-vision floor by `KindColorsTests`"), `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan, `design/S17-D1-four-kind-colors.md` → `design/archive/S17-D1-four-kind-colors.md` *(new folder)*, `design/README.md`.
Do: per the Definition of done. Bump 0.63.9 → 0.63.10 (or the next patch on `main`) in `VERSION`, `core/version.go` and every `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`, in this step's commit. Move the brief with `git mv` into `design/archive/` (new folder), fix its relative links one level deeper, set its **Board** line, replace the README's "None yet." under Archived with a table `| Brief | View | Board | Landed in |` and S17-D1's row, set the map row's Status to `Landed #N`, add a `completed.md` paragraph in the shape of S17-02's (bold title, PR link, what changed for the researcher), then run `python3 scripts/check-plan-docs.py` on the archived brief.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `ColorVisionTests.swift` `deltaE00MatchesSharma` *(new)* | Lab (50, 2.6772, −79.7751) vs (50, 0, −82.7485), normal → 2.0425 ± 0.0001; (50, 2.5, 0) vs (73, 25, −18) → 27.1492 ± 0.0001 (Sharma, Wu and Dalal 2005 test data), through `deltaE00(lab:_:)` | D-5 |
| T-2 | Swift | `ColorVisionTests.swift` `simulationMatchesTheBrief` *(new)* | sRGB `#27495B` vs `#2B6550`: tritanopia → 8.4 ± 0.1; normal → 21.8 ± 0.1. `#95491C` on `#F2CBB2` contrast → 4.3 ± 0.05 | AC-1.4, D-5 |
| T-3 | Swift | `KindColorsTests.swift` `kindsStayApartForEveryReader` *(new)* | Each pair of `drawnTogether`, aqua and darkAqua, each `ColorVision`: ink and line ≥ 12, tint and band ≥ 5. A failure reads `"<a>-<b> <role> <appearance> <vision>: <value>"`; pairs are the 6 unordered pairs of `drawnTogether` | AC-1.2, AC-2.1, D-3, D-4 |
| T-4 | Swift | `KindColorsTests.swift` `kindInkReadsOnItsWashChipAndBand` *(new)* | Each `drawnTogether` entry, aqua and darkAqua: `contrastRatio(ink, tint/chip/band)` ≥ 4.5 | AC-1.3, AC-2.1 |
| T-5 | Swift | `KindColorsTests.swift` `eachKindResolvesItsStatics`, `typeKeysWithoutASetAreNeutral` (kept) | Each case resolves its `PVKindColors` static; `organization` → `.neutral` | AC-2.2, D-4 |

AC-1.1 is checked by reading the board's hexes against the diff (DoD). Must stay green: everything `scripts/check-pr.sh` runs; `PVListTests` and `PropertiesModelTests` read these tokens.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each; AC-1.1 by listing each board hex beside its token
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed
- [ ] Sweep: "S6-D1" and "iron, copper, verdigris" rg'd in PVColor.swift and macos/App/DesignSystem/README.md with no stale family names for the kinds; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] UI matches the brief inventory; no new kit primitive
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] PR description: what shipped, the board's KC-7 ΔE00 and contrast tables, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project's busiest Evidence graph with person, event and place cards, a promoted card and all four bridge kinds, in light and dark. Cards, chips, footer bands, edges and the Connect rubber band draw the board's colors and read apart (AC-1.5).
2. Stretch the window past 1600pt: nothing moves; only colors changed (KC-W1).
3. Select a card: the accent border and halo read as selection. An uncited card reads as not cited beside each kind (KC-5).
4. In System Settings › Accessibility › Display › Color Filters, turn on Protanopia, then Deuteranopia, then Tritanopia: the three cards and their edges still read apart each time (AC-1.5).
5. Open Properties: person, event and place strips in the new inks; Source and bridges as before. Open Promote: each kind tile in its new colors.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A transcription slip | T-3 and T-4 fail on most slips; AC-1.1 lists every hex |
| The helper's math differs from the board's | T-1 and T-2 pin it to published and brief values |

**Stop and report if:**

- The Claude Design link does not open, or the board's tokens/colors.css has no organization values.
- T-3 or T-4 fails on the board's values as transcribed. Report the failing pair, role and value; do not change a value.
- The board changes a layout, component, mark or copy, or adds a color role.
- `rg -n "subject(Person|Event|Place|Organization)(Ink|Tint|Line|Chip|Band)" macos/App` finds a use outside `PVColor.swift`.

## 12. Open questions

None.

## 13. PR

**Title:** S17-03 — Four kind colors
**Body:** objective in one sentence; what shipped against each US; the KC-7 tables from the board; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-03-four-kind-colors.md`.
