# Review — S16-76 Drafts carry the marks they read

**Verdict:** round 1 — Fits with changes — Ready with changes. Every finding answered; round 2 pending
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
All answered by the user on 2026-11-28:
- **Planning.** The Source page's live board is in scope: one rule for every metadata write (settle in `normalizeFor`), and the Source page sends the held mark. The working rule was widened.
- **M-1.** The Source date write settles too, and `valuemark.invalid` with its copy is deleted. The working rule, the Spike 15 rule "A value can be marked unknown or supplied" and S15-41's **Also** item were updated.
- **M-5.** `.cursor/rules/swift-tests.mdc` stays as written: no Swift test of the `GoStore` mapping. T-5 (the mapping test) and D-10 (dropping `private` from the map functions) were removed. The marks are pinned through the engine (T-4) and the store protocol (T-6).

## Writer's own calls
- Swift's mark is an enum with two cases, held as an Optional, not two Bools (D-4).
- A changed mark alone counts as a change on a draft board (D-8), so S15-41's control enables Save.
- After a Save, a draft sheet takes the rows the engine answered (D-9). This was M-3's option (a), chosen here: it is the engine-as-truth option, and option (b) is a client copy of `Settle`.
- The field names stay `mark` and `dateMark`, matching the wire and the working rule (M-8).
- `setMetadata`'s new `mark` parameter has no default (D-7).

## Round 1

### M-1 · blocker · The date write keeps `Validate`, and S16-74 is the next PR to hit the refusal
**Answer:** To user → answered (settle, and delete the error). Fixed: D-1 and D-3, STEP-1, STEP-2, T-3, AC-2.6, AC-2.7, **Deletes**, and the map's rules.

### M-2 · blocker · `MetadataBoardHost.set` has no mark, so S15-41 must fork the host protocol
**Answer:** Fixed. D-6: `set(fieldID:valueText:mark:)`, with `MetadataBoardModel` passing the held mark. STEP-5 and T-5.

### M-3 · blocker · The draft host keeps `.unknown` on a row with text
**Answer:** Fixed with option (a). D-9: `didSave(_ rows:)` takes the engine's rows, and `writeUpdate` returns the rows. AC-1.3 and T-7. Option (b) would copy an engine rule into the client, so it was not offered.

### M-4 · blocker · `CatalogInheritedMetadataValue.isUnknown` stays as a second mapping
**Answer:** Fixed. D-5, STEP-4.

### M-5 · blocker · T-5 / D-10 go against `swift-tests.mdc`
**Answer:** To user → answered (keep the rule). T-5 and D-10 were removed, and the Out line says why.

### M-6 · major · Use `init?(wire:)` / `var wire`
**Answer:** Fixed. D-4, with the type in `Platform/ValueMark.swift` *(new)*.

### M-7 · minor · `normalizeFor` returns three values
**Answer:** Fixed. D-2: `normalizeFor` returns `(Input, error)`, `putValueTx` takes `Input`, and one `settledMark` serves both the read and the write.

### M-8 · minor · `mark` already means a glyph
**Answer:** Declined for the fields. The wire field, the working rule and S15-41's entry all name `CatalogMetadataEntry.mark`. `PVMarkKey` is a different type on different structs, so the compiler keeps them apart. `markSaved()` is renamed (`didSave`), because its signature changes anyway. The search line is corrected.

### M-9 · minor · `setMetadataMarks` breaks the `…Calls` naming
**Answer:** Fixed. `setMetadataCalls` (D-10, Codebase fit, T-6).

### Written once (minor)
**Answer:** Fixed. D-10 points at Codebase fit instead of restating it. D-5's mapping is no longer a separate static.

### X-1 · major · Four `MARKETING_VERSION` lines
**Answer:** Fixed in the header, STEP-7 and the DoD.

### X-2 · major · T-7's mark-only change has no host method
**Answer:** Fixed. T-7 assigns `host.entries[1].mark`.

### X-3 · major · T-4's request is unspecified
**Answer:** Fixed. T-4 copies `TestUpdateArtifactMetadata`'s helper and names the fields and the response board.

### X-4 · major · T-6's fixtures are unnamed
**Answer:** Fixed. T-6 names the field helper and the raw initializer.

### X-5 · minor · Where the new properties go
**Answer:** Fixed. They are declared last (Codebase fit).

### X-6 · minor · T-2's second draft deletes a row
**Answer:** Fixed. The draft keeps f2, and T-2 expects one change.

### X-7 · minor · STEP-6 doc locations
**Answer:** Fixed. STEP-7 gives each sentence and heading, and the full path of `completed.md`.

### X-8 · minor · D-9's fake changes have no test
**Answer:** Fixed. T-8.

### X-9 · nit · Stale S15-41 wording
**Answer:** Fixed. The §3 Out line was rewritten, and the S15-41 item is retired in the map.

### X-10 · nit · The manual check is hard to carry out
**Answer:** Fixed. §10 points at T-4, T-6 and T-7 for the marks, and checks only that saving still works.

## Cost
Plan: 4,162 words at round 1, about 4,700 after the answers (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 150k |
| 1 | executability | sonnet | 131k |
