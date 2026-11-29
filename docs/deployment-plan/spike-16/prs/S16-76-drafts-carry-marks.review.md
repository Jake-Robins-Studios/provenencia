# Review — S16-76 Drafts carry the marks they read

**Verdict:** Fits with changes — Ready with changes. Every blocker Fixed, every To user item answered (2026-11-28): Planned
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
All answered by the user on 2026-11-28:
- **Planning.** The Source page's live board is in scope: one rule for every metadata write (settle in `normalizeFor`), and the Source page sends the held mark. The working rule was widened.
- **M-1.** The Source date write settles too, and `valuemark.invalid` with its copy is deleted. The working rule, the Spike 15 rule "A value can be marked unknown or supplied" and S15-41's **Also** item were updated.
- **M-5.** `.cursor/rules/swift-tests.mdc` stays as written: no Swift test of the `GoStore` mapping. T-5 (the mapping test) and D-10 (dropping `private` from the map functions) were removed. The marks are pinned through the engine (T-4) and the store protocol (T-6).

## Writer's own calls
- Swift's mark is an enum with two cases, held as an Optional, not two Bools (D-4).
- A changed mark alone counts as a change on a draft board (D-8), so S15-41's control enables Save.
- After a Save, a draft sheet takes the rows the engine answered (D-9). This was M-3's option (a), chosen here: it is the engine-as-truth option, and option (b) is a client copy of `Settle`.
- The field names stay `mark` and `dateMark`, matching the wire and the working rule (M-8); `markSaved` keeps its name and gains a rows parameter (M-11). The sheet calls it only when its write sent a draft (X-14).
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

## Round 2

Round-1 answers checked by both reviewers: they hold, except where noted below. These fixes made after round 2 were not re-reviewed by agents; the ship-pr review covers the code.

### M-10 · blocker · `ValueMark.swift` puts protobuf types outside the store
**Answer:** Fixed — `CatalogValueMark` is declared in `GenealogyStore.swift`; its `init?(wire:)` / `var wire` extension lives in `GoStore.swift` beside `CatalogDerivedRowKind`'s (D-4, Codebase fit, §6 macOS, STEP-4). No new file.

### M-11 · blocker · `didSave` names one concept twice; the sweep cannot pass
**Answer:** Fixed — the method keeps its name as `markSaved(_ rows:)`, as `CitationObservationRows.markSaved(_:)` does (D-9, Codebase fit, Deletes, T-7); the sweep's terms are narrowed to the deleted API.

### X-11 · blocker · The DoD sweep cannot reach no hit
**Answer:** Fixed — the sweep names `host\.markSaved\(\)` and the deleted `isUnknown` forms, and says `EvidenceGraphModelTests`' local `isUnknown()` stays; `markSavedMovesTheBaseline` calls `markSaved(host.entries)` (T-7).

### X-12 · blocker · STEP-2's check cannot pass
**Answer:** Fixed — the `TestMetadataValueMarks` step rewrite moves into STEP-2, whose check runs the handler package too; STEP-3 adds only `TestMetadataDraftMarks`.

### X-13 · major · T-3's date cases unspecified
**Answer:** Fixed — T-3 gives each case's start state and result ({nil, both} → unknown) and re-sets 1880 supplied before the handler test's next block.

### X-14 · major · `markSaved(_:)` when no write ran
**Answer:** Fixed — D-9: called only when the write sent a draft; otherwise the host is left as it is.

### X-15 · major · T-7's fixture leaves choices open
**Answer:** Fixed — T-7 names the fixture rows (url suggested), the reorder arguments and five cases, each on a fresh host.

### X-16 · major · The fake host's `Call.set` payload
**Answer:** Fixed — T-5: a third payload, existing asserts gain `nil`.

### X-17 · minor · Small names in T-4 and T-6
**Answer:** Fixed — T-4 names `m.extra` and the `SetMetadata` mark; D-10 says the fake's `setSourceDate` takes no mark.

## Cost
Plan: 4,162 words at round 1, about 4,700 after the answers (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 150k |
| 1 | executability | sonnet | 131k |
| 2 | maintainability | opus | 140k |
| 2 | executability | sonnet | 135k |
