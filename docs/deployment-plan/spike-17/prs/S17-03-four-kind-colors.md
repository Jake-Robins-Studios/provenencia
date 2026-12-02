# S17-03 — Four kind colors

**Status:** Landed in [#1098](https://github.com/Jake-Robins-Studios/provenencia/pull/1098) (2026-12-02)
**Landed:** The version bump is 0.63.12 to 0.63.13 because `main` was already past 0.63.9. STEP-2's tables were compared with the board's KC-7 tables in review (kc-2 and kc-3 on the Evidence graph canvas): all 192 ΔE00 values and 24 contrast ratios equal. Review added one change past colors: an unpromoted card's Promote label and icon now draw in the kind's ink instead of the secondary grey, because the grey fell below 4.5:1 on the new person band (4.31:1) and would on organization's (3.03:1). Otherwise no differences.
**Spike / slice:** Spike 17 · Slice 2 — Kind colors
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D1](../design/archive/S17-D1-four-kind-colors.md), board agreed 2026-12-02
**Board:** the design system [7AZ8cscWF3f5Wz7gQ39cMe](https://claude.ai/artifact/7AZ8cscWF3f5Wz7gQ39cMe) (its `project/tokens.json` holds the `subject-*` tokens and their families: person lapis, event copper, place verdigris, organization plum; no new ramp; a shared `subject-chip`), and the refreshed views: Evidence graph [VTZV29RdLdoNapYLDiEEZd](https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd), Promote [GpPt9dr1dvjtqdCYmZNAFj](https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj), Properties [XRS4WQDZbaDa7jAzVKYQdc](https://claude.ai/artifact/XRS4WQDZbaDa7jAzVKYQdc). The implementer runs locally and opens them
**Depends on:** S17-02 (landed [#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085)), S17-D1
**Blocks:** S17-04
**Branch:** `s17-03-four-kind-colors`
**Version bump:** patch — new colors on existing views, no feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** working rule "Four kind colors are drawn as a set" ([map](../deployment-plan.md#kinds-and-vocabulary)); bar outcome 1; kit [`README.md`](../../../../macos/App/DesignSystem/README.md) § Provenance and § Token file map
**Planned:** 2026-12-02 against `main` @ `1837042`
**Review:** [`S17-03-four-kind-colors.review.md`](S17-03-four-kind-colors.review.md) — Fits — Ready with changes, answered; 2 rounds; tests reshaped by the user afterwards (no lasting floor test)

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

Person, event and place cards on an Evidence graph each get a color of their own, chosen with organization's as a set of four on the S17-D1 board. The four stay apart under protanopia, deuteranopia and tritanopia, and their ink stays readable on the card. The board proves that floor; this PR transcribes its values into the design system and rechecks them once. Organization's tokens land now, unused by any kind until S17-04.

**Why now.** S17-04 draws the first organization card. Its color has to be chosen beside the other three, and person and place already read as one blue-green (bar outcome 1).

**What stays.** Every layout, component, mark and string, and the token names: only values change (§3 Out).

## 2. User stories

**US-1.** As a researcher, I tell a person, an event and a place card apart at a glance, also with a color-vision deficiency.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The S17-D1 board's agreed values | Each of the 30 person, event and place token values in `PVColor.swift` equals the board's hex, light and dark |
| AC-1.2 | The transcribed values, every pair of the four kinds, light and dark, normal vision and each simulation | Ink and line ΔE00 ≥ 12; tint and band ΔE00 ≥ 5 (KC-2), by STEP-2's one-off check |
| AC-1.3 | Each kind's transcribed ink, light and dark | Contrast ≥ 4.5:1 on its tint, chip and band (KC-3), by STEP-2's one-off check |
| AC-1.4 | A graph with person, event and place cards in light and dark, and in each macOS color filter | The three cards and their edges read apart (manual check) |

**US-2.** As S17-04, organization's colors are ready and already proven against the others.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `PVColor.subjectOrganization{Ink,Tint,Line,Chip,Band}` | Exist with the board's values and are in the AC-1.2 and AC-1.3 check |
| AC-2.2 | Type key `organization` | Still draws `PVKindColors.neutral` (no `PVKindColorSet` case) |

## 3. Scope

| In | Covered by |
| --- | --- |
| New person, event and place values; organization's five tokens (KC-1, KC-4, KC-6, KC-8) | STEP-1, AC-1.1, AC-2.1 |
| A one-off recheck of the floor on the transcribed values (KC-2, KC-3) | STEP-2, AC-1.2, AC-1.3 |
| Distance and contrast tables in the PR body (KC-7) | STEP-2, DoD |
| Nothing moves at Wide (KC-W1) | Manual check 2 |
| Docs: map, brief archive | STEP-3 |

| Out | Home |
| --- | --- |
| A unit test or helper that keeps checking the floor after this PR | not planned: the values are chosen once and do not change (user, 2026-12-02) |
| `case organization` in `PVKindColorSet`, organization cards and bridges | S17-04 |
| Any layout, copy, mark or component change | not planned |
| New colors for the accent, `graphRing`, bridges, Source, record or value types, even when a kind's ink is iron | not planned: KC-5 is the board's call |
| A theme picker or high-contrast variant | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Tokens | `macos/App/DesignSystem/Tokens/PVColor.swift` `PVColor.subjectPerson*`, `subjectEvent*`, `subjectPlace*` (lines 149–176) | Iron, copper, verdigris; light person and place inks are ΔE00 8.4 apart under tritanopia; light event and place ink on band are 4.3:1 and 4.4:1. The `// MARK:` comment names S6-D1 and the old families |
| Ramps | `PVColor.swift` `PVPalette` | Seven pigment ramps, steps 100–900 |
| Sets | `PVColor.swift` `PVKindColorSet`, `PVKindColors`, `PVKindColors.init(typeKey:)` | Three cases; unchanged by this PR |
| Readers | `EvidenceCardView.swift`, `EvidenceGraphEdgeLayer.swift`, `EvidenceGraphPalette.swift`, `EvidenceGraphView.swift`, `SubjectTypeChrome.swift` `PropertiesTypeChrome.ink`, `PromoteView.swift` `PromoteKindTile` | Read `PVKindColors(typeKey:)`; unchanged |
| Tests | `macos/ProvenenciaTests/KindColorsTests.swift` `everyPrimaryKindHasASet`, `eachKindResolvesItsStatics`, `typeKeysWithoutASetAreNeutral` | Compare by token name; unchanged and pass with any values |

**Precedent.** Token transcription follows the kit [`README.md`](../../../../macos/App/DesignSystem/README.md) § Provenance: values copied from tokens/colors.css, never invented.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Values come only from the agreed board's tokens/colors.css kind block, through the user's Claude Design link; organization's as five `PVColor.subjectOrganization*` statics after place's | Kit README: tokens mirror the CSS one to one | Tuning a value in Swift |
| D-2 | A new pigment ramp the board adds (KC-4) goes into `PVPalette` with all five steps; the board's shared `subject-chip` token is one `PVColor.subjectChip` and each kind's `…Chip` is that token, as its CSS aliases it; any other aliased value is the token it names; otherwise values are `PVPalette` steps or `PVPalette.hex` literals, as today | Same shape as the existing tokens | — |
| D-3 | The floor is checked once, in STEP-2, by a script outside the repo using the brief's § 2.1 math. Nothing is committed: no test, helper or script (user, 2026-12-02) | The values are chosen once and will not change | A lasting Swift floor test |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVColor.subjectOrganizationInk`, `…Tint`, `…Line`, `…Chip`, `…Band` *(new)* | token | `PVColor.subjectPlace*` | Same shape, one per role |
| `PVColor.subjectChip` *(new)* | token | `PVColor.subjectPersonChip` | The board shares one chip across kinds (D-2) |

**Builds on.** `PVKindColorSet` and `PVKindColors(typeKey:)` from S17-02.
**Deletes.** The old person, event and place values and the `// MARK:` comment naming S6-D1's families (replaced). No code becomes dead.
**Next adds.** S17-04: `case organization` in `PVKindColorSet` reading the five tokens.

### Reach

None — no new path into existing code: the readers draw the same sets.

### Scale

None — tokens are constants.

### Edges

- **Assumptions.** Every reader takes a role from one kind's set; none compares kinds. `PVKindColors.neutral` and the accent are outside the floor (KC-5 is the board's, manual check 3).
- **Neighbors.** `organization` keeps drawing neutral (`typeKeysWithoutASetAreNeutral`); bridges keep `textMuted` on Properties (`PropertiesModelTests.typeInkReadsTheKind`).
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
| Kind color tokens | `PVColor.subject*` | `PVColor.swift` | New values (D-1); the `// MARK:` and band comments name S17-D1 and each kind's family |

Accessibility: the floor (D-3) is the accessibility change; no label or keyboard change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Transcribe the board's colors**
Files: `macos/App/DesignSystem/Tokens/PVColor.swift`. Skill: `add-ui-component`.
Do: D-1, D-2. Replace the 30 person, event and place values with the board's `subject-*` tokens; add `subjectChip` before them and organization's five after place's; rewrite the `// MARK:` comment and the band comment to name S17-D1 and each kind's family.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -only-testing:ProvenenciaTests/KindColorsTests -only-testing:ProvenenciaTests/PropertiesModelTests` passes. This proves the tokens compile, not their values.

**STEP-2 — Recheck the floor once**
Files: none in the repo. A throwaway script in a temporary folder.
Do: D-3. Read the 40 transcribed hexes back out of `PVColor.swift` (not the board), and compute with the brief's § 2.1 method: ΔE00 for each of the 6 pairs × 4 roles (ink, tint, line, band) × light and dark × normal and the three simulations, and the 24 contrast ratios of KC-3. Compare with the board's KC-7 tables; paste both tables into the PR body.
Check: every value meets its floor and matches the board's to 0.1. A difference from the board is a transcription slip, fixed in STEP-1's file; a value that matches the board but misses its floor is a Stop condition. `git status` shows no new file.

**STEP-3 — Docs**
Files: `docs/deployment-plan/spike-17/completed.md`, `deployment-plan.md` (map row), this plan, `design/S17-D1-four-kind-colors.md` → `design/archive/S17-D1-four-kind-colors.md` *(new folder)*, `design/README.md`.
Do: per the Definition of done. Bump 0.63.9 → 0.63.10 (or the next patch on `main`) in `VERSION`, `core/version.go` and every `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`, in this step's commit. Move the brief with `git mv` into `design/archive/` (new folder), fix its relative links one level deeper, set its **Board** line, replace the README's "None yet." under Archived with a table `| Brief | View | Board | Landed in |` and S17-D1's row, set the map row's Status to `Landed #N`, add a `completed.md` paragraph in the shape of S17-02's (bold title, PR link, what changed for the researcher), then run `python3 scripts/check-plan-docs.py` on the archived brief.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

None new (D-3). Kept:

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `KindColorsTests.swift` `typeKeysWithoutASetAreNeutral` (kept) | `organization` → `.neutral` | AC-2.2 |

`KindColorsTests` and `PropertiesModelTests` read these tokens by name and must stay green, as everything `scripts/check-pr.sh` runs. AC-1.1 is checked by listing each board hex beside its token; AC-1.2, AC-1.3 and AC-2.1 by STEP-2's tables, which include organization.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: AC-1.1 by listing each board hex beside its token; AC-1.2 and AC-1.3 by STEP-2's tables; the rest by manual check or the kept tests
- [ ] No test, helper or script was added (D-3)
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy changed
- [ ] Sweep: "S6-D1" and "Person = iron" rg'd in PVColor.swift and macos/App/DesignSystem/README.md with no stale family names for the kinds; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] UI matches the brief inventory; no new kit primitive
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] PR description: what shipped, the board's KC-7 tables beside STEP-2's, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project's busiest Evidence graph with person, event and place cards, a promoted card and all four bridge kinds, in light and dark. Cards, chips, footer bands, edges and the Connect rubber band draw the board's colors and read apart (AC-1.4).
2. Stretch the window past 1600pt: nothing moves; only colors changed (KC-W1).
3. Select a card: the accent border and halo read as selection, not as a kind. An uncited card keeps its dashed neutral shell (KC-5).
4. In System Settings › Accessibility › Display › Color Filters, turn on Protanopia, then Deuteranopia, then Tritanopia: the three cards and their edges still read apart each time (AC-1.4).
5. Open Properties: person, event and place strips in the new inks; Source and bridges as before. Open Promote: each kind tile in its new colors.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A transcription slip | STEP-2 reads the values back out of `PVColor.swift` and compares with the board; AC-1.1 lists every hex |

**Stop and report if:**

- A board link does not open.
- STEP-2 finds a value that matches the board but misses its floor. Report the pair, role and value; do not change a value.
- The board changes a layout, component, mark or copy, or adds a color role.
- `rg -n "subject(Person|Event|Place|Organization)(Ink|Tint|Line|Chip|Band)" macos/App` finds a use outside `PVColor.swift`.

## 12. Open questions

None.

## 13. PR

**Title:** S17-03 — Four kind colors
**Body:** objective in one sentence; what shipped against each US; the KC-7 tables from the board beside STEP-2's; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-03-four-kind-colors.md`.
