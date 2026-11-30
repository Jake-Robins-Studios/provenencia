# Ship log — S15-46 A field's unknown text is editable

**Plan:** [`S15-46-field-unknown-text.md`](S15-46-field-unknown-text.md) · **Branch:** `s15-46-field-unknown-text` · **PR:** #1057
**State:** ready

## Round 0 — implement
Head `b8b2c3079`. Gate PASS (orchestrator run). Report deviations: FakeStore trims unknown text on create/update like the engine; VERSION was 0.60.1, so the bump is 0.60.1 → 0.61.0; `VocabularyLabeledSection(label:text:)` is an extension where `Content == Text`; `.review.md` and `design/README.md` links retargeted to the archived brief; one earlier gate run failed on `promotealign` `TestLargeSourceBudgets/after_a_handle_commit` timing (50.9 ms vs 36.6 ms), passed alone and in later runs. Manual check not run; board frames not opened (Claude Design MCP not connected; built from plan § 6).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. Verdicts: CON clean, MNT changes needed, UX clean, SEC+PRF clean (no findings).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `Update` keeps its own copy of `UpsertTx`'s update path | Fix now → F-1 | verified: `metadatafields.go` `Update` repeats `UpsertTx`'s `next := existing` / `rowchange.Updated(…)` / `tx.Exec(sqlUpdate, …)`; this PR edits that copy (same-pass cleanup, D-1's "one path") |
| UX-1 | UX | minor | Locked Unknown text section reads as two loose texts; id lands on both | Fix now → F-2 | `VocabularyLabeledSection.body` is a bare `VStack`; neighbors use `.accessibilityElement(children: .combine)` (`SourceTypeFormatsSection.swift:218`); file changed by this PR; one line |
| MNT-2 | MNT | minor | FakeStore trims the unknown text | Fix now → F-3 | plan STEP-4 says "stores it"; `swift-tests.mdc` says FakeStore does not re-implement engine rules; no test sends padded text |
| MNT-3 | MNT | minor | `Draft` hand-writes its memberwise init | Fix now → F-4 | `MetadataModel.swift:31-36`; moving `init(field:)` to an extension restores the synthesized init (D-6 "one init") |

Nits (logged): `CON-1 · MetadataModelTests.swift:303 · blank line before /// T-5` · `CON-2 · CatalogMutation.swift:222 · boardVocabulary doc could name a field's unknown text` · `UX-2 · MetadataModel.swift:136-139 · padded-only edit counts as dirty (D-6: Swift does not trim)` · `MNT-4 · GenealogyStore.swift:1552 · unknownText default "" (D-6 sets it)`

### Fix plan 1

**F-1 — `Update` writes through `UpsertTx`** (from MNT-1)
Files: `core/database/metadatafields/metadatafields.go`.
Failing test first: none (refactor; `TestCreateUpdateGetByID`, `TestUpdateMetadataField`, `TestEvidenceGraphsResolve` cover the behavior and must stay green).
Do: keep `Update`'s by-id checks (tx nil, id length 16, trimmed label non-empty, `dataTypeOK`, `getByID`, `vocabkey.Editable` → `ErrLocked`, data type equals the stored one). Then call `UpsertTx(tx, Field{Key: existing.Key, Origin: existing.Origin, Label: label, DataType: existing.DataType, Description: description, UnknownText: unknownText})`. No changes → return `existing, nil, nil`; else return `getByID(tx.Tx, id)` with the changes, as `Create` does. Delete `Update`'s own description/unknown trims, its `next`/`rowchange.Updated` diff and its `tx.Exec(sqlUpdate, …)`. Keep the doc comment true (it now says the write goes through `UpsertTx`).
Check: `grep -n "sqlUpdate\|rowchange.Updated" core/database/metadatafields/metadatafields.go` prints only the lines inside `UpsertTx` (plus the const); scripts/check-pr.sh PASS.

**F-2 — The locked section is one accessibility element** (from UX-1)
Files: `macos/App/Features/CatalogVocabulary/VocabularyChrome.swift`.
Do: add `.accessibilityElement(children: .combine)` to the `VStack` in `VocabularyLabeledSection.body`, so the label and value read as one element and `metadata.detail.unknownText` lands on it.
Check: scripts/check-pr.sh PASS.

**F-3 — FakeStore stores the unknown text as given** (from MNT-2)
Files: `macos/App/Platform/FakeStore.swift` (create and update, ~:1714, :1743); the plan's Landed note.
Do: drop the trim; store `unknownText` as passed. Remove the FakeStore-trims deviation from the plan's Landed note.
Check: T-5 – T-7 pass; scripts/check-pr.sh PASS.

**F-4 — `Draft` keeps its synthesized memberwise init** (from MNT-3)
Files: `macos/App/Features/Metadata/MetadataModel.swift`.
Do: move `init(field:)` into `extension MetadataModel.Draft { … }` and delete the hand-written `init(label:dataType:description:unknownText:)`. Callers keep compiling against the synthesized init.
Check: scripts/check-pr.sh PASS (swift-warnings included).

## Round 1 — fix
Head `3d9b427dc`. Gate PASS (orchestrator run). F-1 – F-4 done, one commit each. UX-1 Resolved (`.accessibilityElement(children: .combine)` on the section's `VStack`), MNT-2 Resolved (FakeStore stores as given; Landed note bullet removed), MNT-3 Resolved (`init(field:)` in `extension MetadataModel.Draft`, hand-written init gone): read by the orchestrator. MNT-1 goes to round 2.

## Round 2 — review
Reviewers: MNT (MNT-1 major). Scope: `b8b2c3079...3d9b427dc`.

MNT-1 Resolved: `Update` keeps its by-id checks and writes through `UpsertTx`; `sqlUpdate` / `rowchange.Updated` appear only in `UpsertTx` and the const. No new findings. No Fix plan 2.

## Result
Gate PASS at `3d9b427dc` · `origin/main` unmoved since the branch was cut (`0988172e3`) · CI pending at ready · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,392 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 198k |
| 1 | CON | opus | 81k |
| 1 | MNT | opus | 79k |
| 1 | UX | opus | 60k |
| 1 | SEC+PRF | opus | 54k |
| 1 | implementer (fix) | sonnet | 82k |
| 2 | MNT | opus | 35k |
| | **Total** | | **589k** |
