# Review — S20-29 The Artifact sheet adds a file to an Artifact that has none (with brief S20-D1)

**Verdict:** round 1 — maintainability Fits with changes (one blocker), executability Not ready (two blockers); all fixed. Round 2 below.
**Rounds:** 1 of 2 so far. **Reviewers:** maintainability (opus), executability, fresh context, read-only

## To user

- The damaged row's placeholder (an Artifact whose File row is unreadable) still says "Add file" while its click does nothing (from M-3). Recommendation: not this PR, which keeps the row's look; logged as an Out line. Asked in the planning report (2026-12-12).

## Writer's own calls

- One save sequence for both modes over `written`; `saveCreate` folds into it (D-1, from M-1).
- `CatalogArtifact.takesFirstFile` is the one client read of the first-attach rule (D-5, from M-3).

## Round 1

### M-1 · blocker · Two "update, then ingest" sequences in one model, and only the new one holds its effects
**Answer:** Fixed — D-1, D-2; § 6 macOS's three-step sequence over `written`; `writeUpdate` loses the flag and calls no `onSaved`; `created` and `saveCreate` go; STEP-1 rewritten.

### M-2 · major · The shared `attachFile` helper branches on the mode for its toast
**Answer:** Fixed — D-4: the sequence picks the toast after the writes; `attachFile` raises none.

### M-3 · major · "Can this Artifact take its first file" is read in three places with two predicates
**Answer:** Fixed — D-5, `CatalogArtifact.takesFirstFile` in Codebase fit; the damaged row's tooltip is To user (above) and an Out line.

### M-4 · minor · `openAttach(to:)` keeps a name for a job it no longer does
**Answer:** Fixed — D-6: `openFileField(of:)`.

### M-5 · minor · `FileField` is an enum standing in for an Optional
**Answer:** Fixed — `keptFileName: String?`.

### M-6 · minor · The sweep misses two doc comments that name the Add file dialog
**Answer:** Fixed — **Deletes** lists every such comment; STEP-7's check `rg`s the wording.

### M-7 · minor · Stop condition 2 fires on today's registry
**Answer:** Fixed — § 4 Effects row states the registry; the stop condition now fires only on more than one apply.

### M-8 · minor · Facts are stated twice
**Answer:** Fixed — keys only in § Strings; the Precedent paragraph and D-2 no longer restate Codebase fit.

### M-9 · minor · The brief's inventory puts two feature views in the Recipe layer
**Answer:** Fixed — both are Snowflake (Features/Sources) in the brief's inventory.

### X-1 · blocker · The toast order breaks an add test and contradicts T-4
**Answer:** Fixed — D-4 names the order (success toast, then `noteThumbnailRefused`; cards `[.warning, .success]`); `anAddWithNoThumbnailWarns` is in § 8's list.

### X-2 · blocker · Which Artifact `attachFile` gets in edit mode is not said
**Answer:** Fixed — `attachFile(path:to: written!, held:)`; `written` is the last write's answer (Edges, T-3).

### X-3 · major · Stop condition 2 fires in the normal case
**Answer:** Fixed — as M-7.

### X-4 · major · AC-1.6 can be tested
**Answer:** Fixed — T-7 with `updateArtifactError = .savedNotRead(effects: .empty)`.

### X-5 · major · The plan says I don't need the board, but two lines need it
**Answer:** Fixed — the Board line says the plan stays Blocked until the board is agreed.

### X-6 · major · STEP-6's check checks nothing
**Answer:** Fixed — STEP-8 runs `check-plan-docs.py` with no argument.

### X-7 · minor · STEP-5's "if the build needs them"
**Answer:** Fixed — the edit bodies are added in STEP-4, with `L10n.swift` and the catalog in its Files.

### X-8 · minor · Test fixtures and error triggers left to guess
**Answer:** Fixed — § 8's fixture paragraph and T-3's `makeCensus` setup.

### X-9 · minor · `writeUpdate(applyEffects:)` under-specified
**Answer:** Fixed — the flag is gone (M-1); the return type and the metadata-nil rule are in § 6 macOS.

### X-10 · minor · Catalog key IDs and comment texts not given
**Answer:** Fixed — § Strings table and the reworded comments.

### X-11 · minor · Leftover "Add file dialog" wording
**Answer:** Fixed — as M-6, including the `// MARK:` and the `chooseFile` / `clearFile` comments.

### X-12 · minor · STEP-4's `rg` check misses names
**Answer:** Fixed — STEP-6's and STEP-7's checks list every deleted name.

### X-13 · minor · Where the kept name comes from
**Answer:** Fixed — § 6 macOS: `fileDisplayName`, with its fallbacks.

### X-14 · minor · STEP-2 is five changes in one step
**Answer:** Fixed — STEP-2 to STEP-4.

### X-15 · nit · Local `main` is stale
**Answer:** Fixed — the Planned line names `origin/main`. The Implementer block stays verbatim.

### X-16 · nit · Wording mismatches
**Answer:** Fixed — `FileField` is gone; the brief's sample ref is ART-7HQ2M. "File (optional)" in the map is the field's role; the label reads "File" (`optionalFile`).
