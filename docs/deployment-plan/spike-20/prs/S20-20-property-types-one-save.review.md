# Review — S20-20 A new Property and its types are one save

**Verdict:** Fits — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- The handler composes `properties.Create` and `subjectvocab.AppendBinding` in its own `writes.Run` closure, as `CreateCitationWithObservations` composes `applyDraft`, instead of a new `subjectvocab` function (D-1).
- The audit action stays `create_property` for the Property and its bindings (D-4).
- The Swift store sends the ticked type ids sorted (D-5).
- No copy changes: the sheet can reach `subjectvocab.invalid` only through a fault, because Subject types have no delete (D-9).

## Round 1

### X-6 · blocker · STEP-3 renames a symbol that STEP-4 still uses, so STEP-3's check cannot pass
STEP-3 changed the fake's error var while `createAppliesEachWriteAsItLands` (`PropertiesModelTests.swift:512`) still used it until STEP-4.
**Answer:** Fixed — STEP-3 deletes `createAppliesEachWriteAsItLands`; STEP-4 only adds T-2 and T-3.

### X-1 · major · T-1's effects and error-code assertions have no named helper
**Answer:** Fixed — §8 T-1 names `slices.Equal` on `GetEffects().GetLists()` (as `vocabulary_write_effects_test.go`), `errors.As` to `apperr.CodeSubjectVocabInvalid` (as the refused reorder in `subject_defs_test.go`), and `errors.Is(err, errInvalidID)`.

### X-2 · major · Fake `createProperty` check order against its existing throws is not decided
**Answer:** Fixed, then superseded by M-1 — the fake no longer checks binds; `script.enter` stays first and `script.fail` throws there, before anything is stored (D-7).

### X-3 · minor · Fake `appendBinding` helper contract is unstated
**Answer:** Fixed — D-7: the helper neither throws nor returns effects.

### X-4 · minor · The version target is not stated
**Answer:** Fixed — STEP-5 names 0.82.3 to 0.82.4, or the next patch if `main` moved.

### X-5 · minor · No Swift test for a repeated id
**Answer:** Declined — `bindTypeIDs` is a `Set` (D-5), so Swift cannot send a repeat; T-1 covers it in Go, and §8 lists no Swift case for it.

### M-1 · blocker · The fake's failure goes through the bind-error map instead of `script.fail`, which breaks `swift-tests.mdc`
`.cursor/rules/swift-tests.mdc` and `add-swift-test`: no `…Error` var, and a method a PR touches moves to the `script` hook.
**Answer:** Fixed — D-7 scripts a refused create with `script.fail(CoreMethod.createProperty, with:)` and copies no engine refusal; D-8 moves `assignSubjectTypeProperty` onto `script.enter` and `wired` and deletes `assignSubjectTypePropertyErrors`; T-3 is renamed `aRefusedCreateLeavesNothingAndRetryIsTheSameSave`; §4's fake row names the rule.

### M-2 · minor · T-1 can use the handler test helpers that already exist
**Answer:** Fixed — T-1 runs over `rpc` / `mustRPC` and checks the revision's content with `latestRevisionTypes`; Codebase fit names them.

### M-3 · minor · Some facts are written twice
**Answer:** Fixed — the error list lives in §6 FFI only (D-3 points to it, Neighbors drops the D-3 citation); the closure-shape instruction lives in D-1, the Precedent paragraph keeps only what not to copy.

### M-4 · nit · Logging only `subjectTypeIDs` drops the label
**Answer:** Fixed — `CreatePropertyCall { label, subjectTypeIDs }`, as `CopySourceCall` (D-7, Codebase fit, T-2).

## Round 2

### X-7 · major · The fake's `appendBinding` helper does not say who holds `stateLock`
**Answer:** Fixed — D-7: the helper runs inside the caller's `withState`, takes no lock, and does not call `markCatalogSessionHeld`.

### X-8 · minor · The helper's fallback and duplicate behaviour is left to the implementer
**Answer:** Fixed — D-7: the helper is the present body less the error-map line and its returns, keeping the fallback Property and the duplicate no-op.

### X-9 · minor · T-2 and T-3 do not say whether `settleWrites` runs
**Answer:** Fixed — T-2 is set up as `createAppliesEachWriteAsItLands` was, with `settleWrites` after the save.

### X-10 · minor · T-3 duplicates `aCreateLeavesTheSheetToItsSaveAndKeepsItsError`
**Answer:** Fixed — T-3 is named the types-and-retry case beside that test, which stays.

### M-5 · minor · `CopySourceCall` is a `…Calls` array item, not a `script` payload precedent
**Answer:** Fixed — D-7, Codebase fit and T-2 name `FakeCreatePropertyCall`, shaped as `FakeUpdateObservationCall`.

### X-11 · minor · STEP-1 and D-3 wording is loose
**Answer:** Fixed — both point to §6 FFI. §4's `properties.Create` row now says `[]rowchange.Change`.

## Cost
Plan: 3,261 words at round 1, 3,467 at the verdict (check-plan-docs info line), 6% growth.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 86k |
| 1 | executability | sonnet | 49k |
| 2 | maintainability | opus | 79k |
| 2 | executability | sonnet | 61k |
