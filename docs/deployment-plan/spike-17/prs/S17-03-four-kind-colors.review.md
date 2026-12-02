# Review — S17-03 Four kind colors and brief S17-D1

**Verdict:** Fits — Ready with changes, answered; tests then reshaped by the user (no lasting floor test)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- **M-4:** superseded. After the review, the user ruled out lasting tests: the values are chosen once and will not change, so the floor is proved on the board and rechecked once in the PR, with nothing committed (user, 2026-12-02). KC-5 stays the board's and manual check 3's.

## Writer's own calls
- D-3 (reshaped by the user after round 2): no lasting test; STEP-2 rechecks the transcribed values once with a throwaway script. The round-1 and round-2 answers about `ColorVision.swift`, `ColorFixtures` helpers, the `PVKindColors` statics, `drawnTogether` and the `add-swift-test` line (M-1, M-2, M-3, X-4, X-5, X-11) no longer apply: none of that code is planned.
- The brief's § 2.1 math (Machado 2009, CIEDE2000) is used on the board and in the one-off recheck.
- Version bump: patch.

## Round 1

### X-1 · blocker · No board, no values
**Answer:** Declined as a plan defect — expected: status is `Blocked — on board S17-D1` until the user agrees the board. The Board line now says the implementer runs locally and opens the user's Claude Design link (user, 2026-12-02).

### X-2 · major · The version bump is in no step
**Answer:** Fixed — STEP-3 bumps every place, `MARKETING_VERSION` entries included.

### X-3 · major · STEP-1's check cannot confirm the values
**Answer:** Fixed — STEP-1 says its check proves compile and resolve only; STEP-2 says a T-3/T-4 failure is a transcription fix if the token differs from the board, else a Stop.

### X-4 · major · Helper maths left to the implementer
**Answer:** Fixed — D-5 names every constant, the clamp point and the alpha requirement.

### X-5 · minor · `drawnTogether` and failure naming
**Answer:** Fixed — Codebase fit gives its type; T-3 gives the message format and the 6 pairs.

### X-6 · minor · Doc edits under-specified
**Answer:** Fixed — STEP-3 moves the brief with `git mv`, fixes its links, sets the README's Archived row and lints it.

### X-7 · minor · Organization tokens unused until S17-04
**Answer:** Declined — T-3 and T-4 read them; no dead-code check exists in `scripts/check-pr.sh`.

### X-8 · minor · Accent left alone if a kind takes iron
**Answer:** Fixed — Out line: the accent and `graphRing` stay; KC-5 is the board's.

### X-9 · minor · Manual check and Wide
**Answer:** Logged — accepted as is.

### D-F1 · major · Wide frames contradict the frame list
**Answer:** Fixed — brief adds `kc-6b` and `kc-7b`; KC-W1 names them.

### D-F2 · major · Organization specimen details
**Answer:** Fixed — organization's chip shows "Aa"; property-row text and Properties and Promote fixtures named.

### D-F3 · major · KC-2 against the shared dark chip
**Answer:** Fixed — KC-2 lets a dark band differ from the chip, and says to stop and ask the user if a floor cannot be met.

### D-F4 · minor · Unmeasurable requirements
**Answer:** Fixed — KC-5's uncited clause is "unchanged"; KC-4 allows any mix within a ramp; KC-6 names organization's properties; `kc-5` is a crop of `kc-4a`, and the page frames have sizes.

### D-F5 · nit
Logged.

### M-1 · blocker · A second way to resolve a token to sRGB, next to `colorKey`
**Answer:** Fixed — `ColorFixtures.swift` gains `srgba` and `opaqueSRGB`; `colorKey` formats `srgba`; `ColorVision.swift` holds only the math; `add-swift-test` gains a line (Codebase fit, STEP-2).

### M-2 · major · Organization's set built by hand in the test
**Answer:** Fixed — D-4: one `PVKindColors` static per kind; `PVKindColorSet.colors` returns them.

### M-3 · minor · `srgbComponents` drops alpha
**Answer:** Fixed — `opaqueSRGB` requires alpha 1; Edges names the assumption.

### M-4 · minor · Line vs accent left to a manual check
**Answer:** To user — see above.

### M-5 · minor · Shared chip and band literals repeated per kind
**Answer:** Fixed — KC-6 writes a shared value once with `var(--…)`; STEP-1 transcribes a reference as a token.

### M-6 · minor · Written once
**Answer:** Fixed — §1 What stays points at §3 Out; D-4 no longer restates Next adds.

## Round 2

Maintainability: Fits; every round-1 answer checked.

### M-7 · nit · D-5 names a helper that no longer exists
**Answer:** Fixed — D-5 names `opaqueSRGB`.

Executability: Ready with changes; every round-1 answer checked.

### X-10 · major · A shared value cannot be referenced inside a dynamic color
**Answer:** Fixed — STEP-1: a shared value is one `PVPalette` constant named from its CSS variable; both `pvDynamic` halves use it.

### X-11 · minor · The `add-swift-test` line has no text or place
**Answer:** Fixed — Codebase fit gives the bullet and its place.

### X-12 · minor · Three small ambiguities
**Answer:** Fixed — the helper is `opaqueSRGB` throughout; STEP-1 rewires `PVKindColorSet.colors`; STEP-3 gives the map status, `completed.md` shape and the Archived table. `check-plan-docs.py` already scans `design/archive/`.

## Verdict
Fits — Ready with changes, answered. 2 rounds. Open: M-4 (To user). The plan stays `Blocked — on board S17-D1`.

## Cost
Plan: 2,577 words at round 1, about 2,950 at the verdict (scope gained the helper and fixture lines the reviewers asked for).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 129k |
| 1 | executability | sonnet | 98k |
| 2 | maintainability | opus | 82k |
| 2 | executability | sonnet | 90k |

## Board check (2026-12-02)

The agreed board's 40 `subject-*` values (light / dark), checked by the writer with the brief's § 2.1 method; every value meets the floor.

| Kind (family) | Ink | Tint | Line | Band |
| --- | --- | --- | --- | --- |
| Person (lapis) | #2c3b77 / #bbc6eb | #c2cced / #28346c | #91a1da / #3d509d | #b8c3ea / #1f2a58 |
| Event (copper) | #783b16 / #f1c9ae | #f5d3bd / #5d2d10 | #eab38e / #994c1d | #f1c9ae / #512810 |
| Place (verdigris) | #2e6b54 / #63a489 | #dfeee5 / #193327 | #579c80 / #377c62 | #cae3d7 / #17261d |
| Organization (plum) | #432038 / #bb8aad | #cfa8c4 / #47223b | #a97299 / #6d365c | #c497b8 / #3b1e31 |

Chip: one shared `subject-chip`, #fffdf9 / #16130f.

Smallest ΔE00 over the 6 pairs, 4 visions: ink 14.2 light (person–organization, protanopia), 13.2 dark (place–organization, deuteranopia); line 12.5 light (person–place, tritanopia), 13.0 dark; tint 7.7 light, 8.1 dark; band 7.2 light, 8.1 dark. Lowest contrast: place ink on its light band, 4.62:1. Each kind's line is at least 28.6 from the accent (normal vision).
