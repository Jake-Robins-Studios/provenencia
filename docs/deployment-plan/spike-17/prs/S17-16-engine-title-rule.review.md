# Review — S17-16 Engine-owned title rule

**Verdict:** Fits with changes — Ready with changes; every finding answered, no blocker open
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **Promote's "titled by its ref" flag.** Should S17-16 build it now, or should S17-15 build it? Answered (user, 2026-12-01): it moves to S17-15, the only reader.
- **The outliers that title a record with less than the rule.** Answered (user, 2026-12-01): fix all three in this PR. That covers Promote anchors, card footers and delete-impact.
- **Delete-impact copy (M-1).** Records going with a Subject appear only inside the confirm sentence, by ref. Answered (user, 2026-12-01): the sentence names them "Title (REF)" in both the Subject-delete confirm and the Unpromote confirm.
- **FakeStore title choice (M-3).** Answered (user, 2026-12-01): bend `swift-tests.mdc` once in the fake's existing person composer. S18-38 retires it, and its map row now says so.

## Writer's own calls

- **Event's title Property.** It is `event_name`, the first row of the naming matrix (D-1).
- **Where the rule lives.** It is a new pure package, `core/conclusiontitle` (D-2). `conclusiontitle.Label` becomes the one label normalizer for the write too.
- **How the title source is computed.** It is a method computed on each summary row, not a stored field (D-3).
- **Unset wire value.** `UNSPECIFIED` decodes as the ref (D-6).
- **Titles with no summary.** Where no summary was sent, the title is the label, else the ref. This keeps today's fallback in one Swift helper (D-8).
- **Pages.** Pages title from their summary, not from their fields (D-9).
- **The graph key.** The Evidence graph key follows its member handles (D-12).

## Round 1

### X-1 · blocker · `Listed.PrimaryKind` has no path from `projectCanonicalEntity`
**Answer:** Fixed. D-13 says `projectListed` calls `projectCanonicalEntity` itself and gets the kind back as a fourth value. `projectKind`'s arm drops it.

### X-2 · blocker · No `event_name` constant
**Answer:** Fixed. D-1 adds `vocabkey.PropertyEventName`. The other literals stay, as an Out row.

### X-3 · blocker · `session.nameFormat` is not reachable from every `ask` caller
**Answer:** Fixed by M-1's reshape. `orders` defaults to `NameFormatOrders()`, and only the Subject delete and Unpromote pass it (D-15).

### X-4 · major · `matchText` has no row
**Answer:** Fixed. D-5 says each `matcherByKind` entry returns the source. With no summary, the source is `Choose(false, label)`. T-4 covers a blank label.

### X-5 · major · Which `completed.md`
**Answer:** Fixed. STEP-9 gives the full paths.

### X-6 · major · Swift checks cannot run without Xcode
**Answer:** Fixed. §7 gives the exact `xcodebuild` command from `check-pr.sh`, and says the Swift checks run on the user's Mac where there is no Xcode. STEP-6 names its files.

### X-7 · major · T-3 has no file, and STEP-1 does not run it
**Answer:** Fixed. T-3 names `core/database/subjectvocab/vocabkey_test.go`, and STEP-1's check runs that package.

### X-8 · major · Impact handler signatures
**Answer:** Fixed. D-14 gives the signatures, says the read happens inside the existing callback, and says how a row with no summary and an unbuilt kind behave.

### X-9 · minor · Swift test names and the broken `membershipName` test
**Answer:** Fixed. T-9 names its test, and §4 lists `EvidenceGraphModelTests.swift:2168`.

### X-10 · minor · `untitled` test and the Place page's fallback with no summary
**Answer:** Fixed. Deletes moves `untitledIsLabelThenRef` into T-8, and D-9 gives the fallback with no summary.

### M-1 · blocker · The handle that goes with a Subject is a cascade, drawn only as refs in the confirm sentence
**Answer:** To user, answered: the sentence uses "Title (REF)". D-15 rewrites the change to land in `cascadeLines`, used by both confirm copy and Unpromote. AC-3.3, Strings, STEP-8 and T-11 follow. The orders thread through `ask` only where it is used.

### M-2 · blocker · Membership titles in the graph key have no refresh signal
**Answer:** Fixed. In D-12, `EvidenceGraphRows` reports its members as inputs and follows `.touchedHandles`. Reach, T-13 and a Stop condition cover the engine side.

### M-3 · blocker · FakeStore gains a rule; the bend was not listed
**Answer:** To user, answered: bend once. D-16 and **Rules this plan bends** record it, and S18-38's map row gains the title choice.

### M-4 · major · A second kind switch beside `ConclusionSummaryDisplay`
**Answer:** Fixed. D-7 moves `ConclusionSummaryDisplay` to Platform and adds the drawing there. There is no new type.

### M-5 · major · Label trims in several places
**Answer:** Fixed. In D-2, `conclusiontitle.Label` is the one normalizer: `InsertTx` calls it, the S17-14 working rule points at it, and Swift draws the label untrimmed. Round 2 completed the fix (see M-5 below).

### M-6 · minor · `PlaceTitleParts` passes through
**Answer:** Fixed. Deletes removes it.

### M-7 · minor · Guards that miss the next kind
**Answer:** Fixed. T-6 iterates `Built(LayerWire)` and reads the field by name. T-3 drops its order half.

### M-8 · minor · Sweep and docs
**Answer:** Fixed. STEP-9 adds `working-labels.md`, and the DoD sweep lists the deleted names.

### M-9 · minor · Written once
**Answer:** Fixed. The Decisions now point at Codebase fit.

### M-10, M-11, M-12 · nits
**Answer:** All three taken. `kindFact` is unexported, `titleSourceWire` sits beside `eventTitleRules`, and the proto comment says the Event source is derived.

## Round 2

### X-1 · blocker · The Unpromote own-handle confirm never reaches `cascadeLines`
**Answer:** Fixed. In D-15, `PVDeleteImpactCopy.handleName(_:orders:)` words one handle for both `cascadeLines` and `confirmMessageDeletes`. `UnpromoteConfirmItem` stores `orders`. Strings and T-11 cover it. The leave toast stays ref-only (an Out row).

### X-2 · major · `matchText` truth table for Events
**Answer:** Fixed. D-5 says the label is the title only when the source is `label` and the matcher's title is empty; otherwise a non-blank, distinct label is secondary. T-4 adds a labelled Event.

### X-3 · major · T-6 and T-7 fixtures per kind
**Answer:** Fixed. T-6 composes one handle per kind through the catalog and fails when a built kind has no case.

### X-4 · minor · `PrimaryKind` for non-primary types and missing rows
**Answer:** Fixed. D-13 says it is `""` unless `IsPrimaryType`, and `""` on `ErrNoRows`.

### X-5 · minor · `EvidenceGraphRows.inputs` shape
**Answer:** Fixed. D-12 makes it a computed property.

### M-5 · major · `Label` is not yet the one normalizer
**Answer:** Fixed. `conclusiontitle` is a leaf. `eventtitle.Rule.TitleSource()` replaces `OfEvent`. `eventtitle.Choose`, `matchText` and the delete-impact handle row all use `conclusiontitle.Label`. `titleOrRef` stays for vocabulary rows (D-2, D-5, D-13, Go core, Deletes).

## Cost

Plan: 4,621 words at round 1, 5,276 at the verdict (+14%). That is over the 10% growth guideline, for the user to accept or ask for a trim. The added words come from the reviewers' finds: the cascade and Unpromote copy, the graph-key refresh, and the single label normalizer.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 148k |
| 1 | executability | sonnet | 71k |
| 2 | maintainability | opus | 136k |
| 2 | executability | sonnet | 63k |
