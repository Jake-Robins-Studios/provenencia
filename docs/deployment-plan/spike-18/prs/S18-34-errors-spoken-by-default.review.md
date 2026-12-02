# Review — S18-34 Errors are spoken by default

**Verdict:** Fits with changes — Ready. Every round-1 finding is Fixed or Logged; round 2 (executability) raised no new blocker.
**Rounds:** 2. Round 2 ran executability only: both blockers were executability findings, and maintainability raised none. **Reviewers:** maintainability (opus), executability (sonnet), fresh context.

## To user

None.

## Writer's own calls

- **Danger only.** A callout's default follows its tone: danger speaks, info, warning, success and neutral do not. The one non-danger opt-in (`SourceDateDialog`'s clears caption) stays.
- **Typing errors speak.** Field errors that follow typing are spoken, which drops `SourceTypeLabelCheck`'s "typing is silent" choice. The map's Check (the Add Source date line) asks for it.
- **The format warnings stay silent** (`announces: false`): a list present on load, refreshed each reply, each row already a labelled button.
- **The composer is not edited**, but its silent callouts and error lines (the date and name forms it hosts included) start speaking through the kit.
- **Priorities unchanged**: danger callouts and error lines post at high priority.

## Round 1

### Maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | major | "Whether it speaks" on `PVCalloutTone` beside "how loudly" in `AccessibilityAnnouncement`; `PVErrorText` hard-codes `.high` | Fixed — D-1, D-2: `AccessibilityAnnouncement.speaks(danger:announces:)`; `PVErrorText` uses `priority(danger: true)` |
| M-2 | minor | T-2 widened `PVErrorText.announces` access only for a test | Fixed — T-2 dropped, `announces` stays private; T-1 covers the rule |
| M-3 | minor | Error lines that start speaking are not listed; the composer hosts the date and name forms | Fixed — Edges, Neighbors lists them; D-7 names error lines and the hosted forms |
| M-4 | minor | Kit README Field row not updated | Fixed — STEP-3 |
| M-5 | minor | STEP-2 re-lists Deletes; test row in Codebase fit; §1 repeats §4 | Fixed — Steps point at Deletes; test row gone; §1 points at §4 |
| M-6 | nit | Seven hand-written load-failure callouts | Logged — not this PR |

### Executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | STEP-1 removes `announcesError` while its caller changes in STEP-2: the build breaks | Fixed — the label check moved into STEP-1 |
| X-2 | blocker | STEP-3's `rg` also hits comments; "both inits' doc comments" do not exist | Fixed — STEP-1 names the struct comment and `PVErrorText`'s init comment and bars the literal; STEP-2's `rg` skips comment lines |
| X-3 | major | `PVErrorText` sites not surveyed for static-on-load text | Fixed — §4 survey line and Edges, Neighbors: each is an action or typing failure |
| X-4 | major | AC-1.4 named an identifier as a key; which callout | Fixed — AC-1.4 names `PropertiesView.swift:830` and the identifier |
| X-5 | minor | No step or number for the version bump | Fixed — STEP-3 |
| X-6 | minor | How the two `PVCallout` inits change | Fixed — §6 macOS Callout row |

## Cost

Plan: 3,146 words at round 1, 3,255 at the verdict (+3%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 129k |
| 1 | executability | sonnet | 96k |
| 2 | executability | sonnet | — |

## Round 2

Executability: all round-1 answers hold; no new blocker. Ready.
