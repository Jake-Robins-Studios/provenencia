# Review — S15-99 Close Spike 15 as a decisions note

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None. The four product calls were asked before the plan was written (2026-12-01): the archive keeps only the README; the *Evidence Explained* rule goes to `docs/citation-formats.md`; the `{citation.page}` did-you-mean hint and "same key, two origins" are dropped.

## Writer's own calls
- The note's Decisions and Refused text, distilled from the map's Working rules (D-2).
- The ship-log triage: no follow-up needs a new idea section (D-6, §6 Leftovers).
- The style rule's section name and wording edits ("Formats are our own", "types, fields" for "patterns, element kinds", the publisher's name left out) (D-3).
- The rendering fallback rule ("No full format, no text") added to `docs/citation-formats.md` § Rendering (M-2).
- The lint's `multi_pr_ok` exemption removed in this PR (M-3).
- No round 2: both blockers (M-1, X-1, the same finding) were fixed by adding one named edit; no reshape.

## Round 1

### M-1 / X-1 · blocker · The moved file keeps a relative link that breaks after the move
`source-structure-later.md:18` links `../../ideas/source-to-source-relationships.md`, which breaks from `docs/ideas/`; D-4 allowed only two edits.
**Answer:** Fixed — §6 Moved file edit 2 rewrites it; D-4 and AC-4.1 say three edits; T-7 checks the link.

### M-2 · major · "Today's line stays the fallback, in Swift" never reaches a live doc
**Answer:** Fixed — §6 Style rule adds the Rendering paragraph "No full format, no text"; the `CitationLineDisplay.swift:24` comment points at it; §4 row "Rendering fallback"; T-5.

### M-3 / X-7 · major · `check-plan-docs.py` keeps a dead exemption for two deleted briefs
**Answer:** Fixed — §6 Deletes and STEP-6 remove `multi_pr_ok`; §4 row "Lint".

### M-4 / X-2 · major · "§ 6.8 of the Spike 15 map" left in a skill, a Go comment and twice on `seeded-vocabulary.md:83`
**Answer:** Fixed — three Retarget rows (the `seeded-vocabulary.md:83` row now names both "the map" phrases, the skill line 39, `registry.go:8`); T-5 greps `6\.8|the map` in the three files.

### M-5 · major · The skill that writes seeded formats does not reach the style rule
**Answer:** Fixed — STEP-2 adds the link to `add-seeded-vocabulary`'s `seedTypes` bullet; AC-3.2 and T-5 cover it. `add-localized-string` not changed: copy that names the style is rare and the formats doc is one hop from the seed skill.

### M-6 · minor · "No follow-up needs a new home" stated three times
**Answer:** Fixed — the §4 row is gone; D-6's Why trimmed.

### X-3 · major · The plan is not at its base and its review log does not exist
**Answer:** Fixed — this log exists; the plan, log and map row are committed in the planning PR, which merges before the implementer cuts the branch (D-8).

### X-4 · minor · Inbound links row and AC-2.2 omit `metadata-board-redesign.md:61`
**Answer:** Fixed — §4 says 17 of 18 hits have a row and names the exception; AC-2.2 carries it.

### X-5 · minor · STEP-6 leaves the delete command open
**Answer:** Fixed — STEP-6 gives the `git ls-files | grep -zv | xargs git rm` command; T-4's `find` proves nothing untracked is left.

### X-6 · minor · `rg -c` prints nothing for zero matches
**Answer:** Fixed — T-7 expects "no output (exit 1)" for the zero cases.

### X-8 · nit · Note date and style-rule wording
**Answer:** Logged. D-2's date is the date the note is written; D-3's text is §6's, which is the reworded rule.

## Cost
Plan: 4,958 words at round 1, 5,340 at the verdict (check-plan-docs info line); the growth is the rendering paragraph, three Retarget rows and the lint edit the findings asked for.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 121k |
| 1 | executability | sonnet | 107k |
