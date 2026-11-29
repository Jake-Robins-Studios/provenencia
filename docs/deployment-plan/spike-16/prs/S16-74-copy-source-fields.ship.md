# Ship log — S16-74 Copy Source edits the date, description and Private

**Plan:** [`S16-74-copy-source-fields.md`](S16-74-copy-source-fields.md) · **Branch:** `s16-74-copy-source-fields` · **PR:** #1038
**State:** ready

## Round 0 — implement
Base `0325db6cc`. Head `764c41fd6`. Gate PASS (orchestrator run). Report deviations (all in the plan's Landed note): bump is 0.56.0 because `main` was already at 0.55.0; some `sourcecopy_test.go` cases renamed or re-read since the sheet now sends the head; `FakeStore.copySource` records the call before a scripted error; `SourceDateForm` passes Clear through a computed property (Swift compiler crash on a closure in a ternary); the date dialog's "Save will clear" caption sits in a `VStack` with the editor. AC-1.7's scroll and AC-4.1 are manual (§10).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `ReadDraft` still reads the original's head, which `apply` always overwrites | To user | verified: `Copy` is `ReadDraft`'s only production caller (`sourcecopy.go:186`); `apply` sets `Source`, `Date`, `DateMark` unconditionally. Contradicts D-1 "`ReadDraft` is unchanged" |
| MNT-2, CON-2 | MNT, CON | major | `BodyScrollRequest.caller` is always nil | Fix now → F-1 | verified: one construction, `caller: nil` (`PVFormDialog.swift:216`). Dead field this PR made; D-10's behaviour unchanged |
| MNT-3 | MNT | minor | Head spelled as three values in `Draft`, `CopyInput`, `apply`, the handler tuple | To user | reshapes D-1's `CopyInput` fields; rides with the MNT-1 answer |
| UX-1 | UX | minor | Load-error message says only Title and type are kept | Fix now → F-2 | verified: `copySourceLoadErrorMessage` unchanged; the fields sit outside `PVFormLoadArea` |
| UX-3 | UX | minor | Clear date writes focus directly while the focused button goes away | Fix now → F-3 | `SourceFields.clearDate()` writes `focus = .date`; `FocusClaim` is the repo's helper for this |
| CON-1 | CON | minor | No Copy test for a held mark with no date, or an unknown mark with a date | Fix now → F-4 | verified: every sent mark in the tests comes with a date |
| CON-3 | CON | minor | Data model § 4.2 says the sheet shows and changes the mark | Fix now → F-5 | verified: lines 177, 179; no mark control exists (Out, S15-42) |
| UX-2 | UX | minor | A multi-line description lands in a one-line field | To user | changes the agreed board's field on both sheets: a product call |

User answers (2026-11-29): MNT-1 → **Fix now** (F-6; supersedes D-1's "`ReadDraft` is unchanged"); MNT-3 → not taken (user chose the plain fix, not the Head type): **Rejected**; UX-2 → **Fix now** in this PR (F-7; changes the board's one-line Description field on both sheets).

Nits (logged): `MNT-4 · ArtifactSheetModel.swift:83, SourceGraphFormModel.swift:55 · opensAt == .top ? nil : … written twice` · `MNT-5 · SourcesModel.swift:433,454,462 · "sole type is a seed" written three times` · `CON-4 · plan STEP-1 Check · rg scrollTarget still matches two unrelated @State uses`

### Fix plan 1

**F-1 — Drop the dead `BodyScrollRequest`** (from MNT-2, CON-2)
Files: `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift`.
Do: delete `private struct BodyScrollRequest`; pass `whenRequested: AnyHashable(bodyHeight > 0)`. Keep the comment that the first scroll waits for the first measured height. Behaviour of D-10 unchanged.
Check: `rg -n "BodyScrollRequest|caller:" macos/App` prints nothing; scripts/check-pr.sh PASS.

**F-2 — The load-error message names every kept field** (from UX-1)
Files: `macos/App/Platform/L10n.swift` (`copySourceLoadErrorMessage`), `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: "Your entries are kept. Try reading them again. %@" (key and comment updated in the same commit; the comment says the sheet's fields survive a failed read of the parts).
Check: `rg -n "Title and type are kept" macos/App` prints nothing; scripts/check-pr.sh PASS.

**F-3 — Clear date moves focus with `FocusClaim`** (from UX-3)
Files: `macos/App/Features/Sources/SourceFields.swift`.
Do: in `clearDate()`, `FocusClaim.claim($focus, .date)` in place of `focus = .date`, as `SourceDateDialog.swift:68` does.
Check: scripts/check-pr.sh PASS; §10 steps 3 and 5 (manual) confirm focus lands on Year.

**F-4 — Copy tests for a held mark that the sent date settles** (from CON-1)
Files: `core/database/sourcecopy/sourcecopy_test.go` `TestCopy`.
Do: two rows beside "the sent mark reaches the date": "a held supplied mark with no date is dropped" (original 1880 marked Supplied; `allParts`, then `in.Date = nil`, mark left as the original's → copy undated, `DateMark` zero); "a held unknown mark with a date is dropped" (original marked Unknown with no date or as stored; `in.Date = YMD(1880)`, mark left as Unknown → copy dated 1880, `DateMark` zero). Reuse `seedObituary`, `setDate`, `allParts`, `runCopy`. These pass today; they pin the path.
Check: `go test -tags fts5 ./core/database/sourcecopy/ -run TestCopy` passes; scripts/check-pr.sh PASS.

**F-5 — Data model § 4.2 does not promise a mark control** (from CON-3)
Files: `docs/source-layer-data-model.md` lines 177, 179.
Do: line 177: "…date and Private are the sheet's values, filled from the original and changed there; the copy keeps the original's date mark, which the store settles against the date sent." Line 179: "the sheet shows the original's date; its mark is sent unchanged".
Check: `rg -n "date and mark|\(with its mark\)" docs/source-layer-data-model.md` shows no line saying the sheet shows or changes the mark.

**F-6 — `ReadDraft` reads only what a copy can keep from the original** (from MNT-1; user 2026-11-29, supersedes D-1's "`ReadDraft` is unchanged")
Files: `core/database/sourcecopy/sourcecopy.go`, `core/database/sourcecopy/sourcecopy_test.go`.
Do: `ReadDraft` still calls `sources.Lookup` (for `sources.ErrNotFound`) but no longer fills `Draft.Source`, `Date` or `DateMark`; it reads metadata, credibility and Artifacts only. Its doc: "reads the parts a copy can take from a Source on tx (metadata, credibility, Artifacts); the head comes from the request". `apply` keeps setting the head from `in` (its doc unchanged). Fix any `ReadDraft` test that asserted the head. `dateOf` stays as a test fixture. Record the D-1 change in the plan's Landed note.
Check: `rg -n "src\.(Title|Description|Date|DateMark|SourceTypeID)" core/database/sourcecopy/sourcecopy.go` prints nothing; `go test -tags fts5 ./core/database/sourcecopy/ ./api/ffi/handlers/` passes; scripts/check-pr.sh PASS.

**F-7 — Description is a short text area on both sheets** (from UX-2; user 2026-11-29)
Files: `macos/App/Features/Sources/SourceFields.swift`. Skill: `add-ui-component` (compose, no new control).
Do: replace the Description `PVInput` with `PVTextArea(text: $draft.description, lineLimit: 2...6, focus: PVFieldFocus($focus, equals: .description, in: order))`, keeping the accessibility identifier `"\(accessibilityIdentifierPrefix).description"` and the `PVField` label and hint. Return in it follows the kit's multiline rule (S10-08) as the Source page's area does; Tab order unchanged. Note in the plan's Landed note that the board's one-line field changed (user, 2026-11-29).
Check: scripts/check-pr.sh PASS; manual: §10 step 1 with a two-paragraph description shows it whole and Tab leaves the area to the date.

## Round 1 — fix
Head `ed4d1d559`. Gate PASS (orchestrator run). F-1 to F-7 done; F-3 and F-7 share commit `8070b22a1` (same file). Landed notes record D-1 superseded, the text-area Description, the load-error copy and `BodyScrollRequest` removed.

Minors read by the orchestrator: UX-1 **Resolved** ("Your entries are kept…", string and catalog entry together); UX-3 **Resolved** (`FocusClaim.claim($focus, .date)`); UX-2 **Resolved** (`PVTextArea`, `lineLimit: 2...6`, same focus handle and identifier; manual check still to run); CON-1 **Resolved** (two `TestCopy` rows); CON-3 **Resolved** (§ 4.2 lines 177, 179). MNT-2/CON-2 read too: struct gone, `AnyHashable(bodyHeight > 0)`.

## Round 2 — review
Reviewers: MNT (had Fix-now majors MNT-1, MNT-2). Not sent: CON, UX (minors only, read above), SEC+PRF (no findings).

No new findings. MNT-1 **Resolved** (`ReadDraft` reads only the parts; doc says the head comes from the request). MNT-2/CON-2 **Resolved** (struct deleted).

Nits (logged): `MNT-6 · core/database/sourcecopy/sourcecopy.go:37 · Draft doc still says it is "read from an original (ReadDraft)"` · `MNT-7 · PVFormDialog.swift:188-189 · two blank lines left where the struct was`

## Result
Gate PASS at `ed4d1d559` · `main` unmoved since the branch was cut · CI pending · open: none · follow-ups: none · to user: MNT-1 (Fix now), MNT-3 (not taken), UX-2 (Fix now), all answered 2026-11-29

## Cost
Plan: 6,764 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 266k |
| 1 | CON | opus | 128k |
| 1 | MNT | opus | 116k |
| 1 | UX | opus | 95k |
| 1 | SEC+PRF | opus | 53k |
| 1 | implementer (fix) | sonnet | 94k |
| 2 | MNT | opus | 38k |
| | **Total** | | **790k** |
