# Review — S16-99 Close Spike 16 as a decisions note

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None.

## Writer's own calls
- Which ship-log follow-ups are re-homed (about a dozen) and which are dropped as nits with no measured cost; the ideas file each goes to.
- As-of links retarget to `docs/structured-date-model.md`, which holds the dating rule.
- The note's Decisions are a distillation of the map's Working rules and bars; the wording is the writer's.

## Product calls (user, 2026-11-30)
- No bar pass, and the skills stop asking a close for one: "If I've merged a PR, then it's good."
- Delete every design doc, including `cache-architecture.md`; its principles go in the note.
- § Current says Spike 18 — Odds and ends is being planned.

## Round 1

### X-1 · blocker · The template's slice-tree line "S#-99 — Dogfood close / docs" is not changed, so AC-5.1 fails
**Answer:** Fixed — §6 Skill changes Change 4; §4 Bar pass row names line 121; T-8 Key added.

### X-2 · major · The README append on the catalog-query-layer line lands after a status clause
**Answer:** Fixed — §6 README table says to insert before "; the rest went to Spike 16 slice 6g".

### X-3 · major · Retarget rows give doubled or nested phrases
**Answer:** Fixed — each Spike 15 row now quotes the phrase it replaces and gives the whole result.

### X-4 · minor · `structured-date-model.md` does not say as-ofs never conflict
**Answer:** Fixed — the row names `matching-model.md`'s period row as where the claim holds; the sentence stays.

### X-5 · minor · 15 files, not 14
**Answer:** Fixed — §4.

### X-6 · minor · The review log must exist before STEP-7; Status is Draft
**Answer:** Fixed — this log exists; Status is Planned.

### M-1 · blocker · AC-5.1's grep finds "bar pass" in the text Changes 2 and 3 add
**Answer:** Fixed — AC-5.1 and T-8 grep the retired wording (`dogfood pass|dogfood close|Bar pass, the ship`).

### M-2 · major · The Evidence graph key idea proposes a one-off eviction
**Answer:** Fixed — the Re-home text names S16-70's slot: `Deleted: onDelete(self())`, `CatalogDeletedEntity.evidenceGraph`, `deletedWith`, the hidden cap counting graph keys.

### M-3 · major · Refused lists a prefetch and several windows, which were parked
**Answer:** Fixed — both moved to Leftovers with their idea files.

### M-4 · major · "Return a copy" beside `GraphIndex`'s read-only contract
**Answer:** Fixed — the idea extends the contract sentence to `Progress` and `AllProgress`.

### M-5 · minor · The note drops "closed", the marker rule, the section-count rule, the kit README; D-2 and §4 overstate
**Answer:** Fixed — all four added; D-2's Why and §4's Graduated row corrected.

### M-6 · minor · Two Known traps lines repeat existing bullets
**Answer:** Fixed — P-12 appends to "Silent results"; P-13 appends to "One more entry in hand-kept parallel lists", linking both workspace skills.

### M-7 · minor · Pressed dim sits beside its section; the locator idea misses a caller and the existing slot; a mixed fixtures section
**Answer:** Fixed — appended to "Hovering focus rings built by hand" with six callers; `source_read.go` and `graphfill`'s per-Citation parse named; the fixtures section split in three.

### M-8 · minor · Two UX ideas miss precedent
**Answer:** Fixed — `SourceTypeLabelKeyFields`'s `announcesError: check.announces`; the four copies of the board pre-save guard.

### M-9 · minor · The no-bar-pass rule is written four times and misstates the mechanism
**Answer:** Fixed — `plan-spike` owns it, worded through the slice Check; `archive-docs` points at it; the note drops its bullet.

### M-10 · major · No ideas sweep
**Answer:** Fixed — §4 Ideas sweep row; §6 Made stale for `history-menu-labels.md:29`.

### M-11 · nit · Spike 15's map line 69 points at deleted rule text
**Answer:** Fixed — §6 Retarget row.

## Cost
Plan: about 5,990 words at round 1, about 6,370 at the verdict (check-plan-docs info line). Over the 4,500 budget: most of it is text the implementer copies word for word (the note, the Leftovers, the Re-home and Known traps rows).
