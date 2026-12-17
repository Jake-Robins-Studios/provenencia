# Ship log — S20-33 A Place's period reads its as-ofs

**Plan:** [`S20-33-place-period-as-ofs.md`](S20-33-place-period-as-ofs.md) · **Branch:** `s20-33-place-period-as-ofs` · **PR:** #1312
**State:** ready

## Round 0 — implement
Head `cea01fb54`. Lint PASS. Report: version is 0.94.0, not 0.87.0, because `main` was at 0.93.1. AC-1.1's lone as-of takes the shared Date row's as-of path, a spanning row with one listed "as of 1850" line, not the as-of field's own row. EventDetailTests assert the same of an Event, and it shows the same text. Accepted: it is recorded in the Landed note. `PlaceRelationshipDisplay` was added so T-12 can test the related line and its spoken label. Four extra Go tests and one extra Swift test. The dogfood script ran twice on a scratch project and was removed from the tree.

## Round 1 — review
Gate (beside review): PASS (no perf), `cea01fb54`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | The Place Period row never draws or speaks its lead when it lists lines, so "as of 1850–1871" appears nowhere | Fix now → F-1 | Verified. `PVProvenanceValueList.body` draws `listedValues` or `lead`, never both. `spokenValue` speaks the lines when there are more than one. Brief PP-1/PP-2/PP-6, the Period row inventory line ("the lead is followed by lines") and frame `pp-1a` draw the lead above the lines. The Event page shows its lead in the header (`secondaryDate`), and the Place header has none |
| MNT-1, CON-1 | MNT, CON | major | `SeededPropertyKey.startDate` / `.endDate` have no caller | Fix now → F-2 | Verified with `rg`: there are no callers at head. Kept at MNT's major: they invite Swift to pick dating keys again (D-8/D-9) |
| MNT-2 | MNT | minor | Shared dating types and `DateRowDisplay` still say "an event's dating" | Fix now → F-3 | Stale comments in files this PR changes |
| MNT-3 | MNT | minor | Readers handle a missing dating-table row in three different ways; the four-key list is written out by hand | Fix now → F-4 | Small, agreed by D-1 (one table, every reader reads it), and reversible |
| MNT-4, CON-3 | MNT, CON | minor | `TestEventDatingProperties` takes its keys from matching's `EventPeriod()` | Fix now → F-5 | A test this PR changes reads the wrong source (D-1) |
| SEC+PRF | — | — | No findings | — | — |

Nits (logged): `MNT-5 · PlaceRelationshipRow.swift:206 · PlaceRelationshipDisplay.line(for:) only forwards to DateRowDisplay.line(dating:)` · `MNT-6 · compose.go:65 · hoist the list closure above the loop` · `UX-2 · L10n.swift:10911 · emptyPeriod comment "until periods are filled" is stale (rides F-3)` · `CON-2 · EventDetailTests.swift:41 · comment names "the event period registry" (rides F-3)`

### Fix plan 1

**F-1 — The Place Period row draws and speaks its lead above its listed lines** (from UX-1)
Files: `macos/App/Features/Conclusions/ReconciledValueRowModel.swift`, `macos/App/Features/Conclusions/PlaceDetailContent.swift`, `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceParts.swift` (and the `Shown` type it reads), `macos/ProvenenciaTests/PlaceDetailTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Failing test first: in `PlaceDetailTests`, AC-1.2's Period row (start 1860, as-ofs 1850 and 1871) is drawn with its lead above its lines. Assert this through the model flag that `PVProvenanceValueList` reads, and check that the row's accessibility label holds "as of 1850–1871" followed by "from 1860; as of 1850; as of 1871". AC-1.3 and AC-1.4 get the same checks. AC-1.1 (a lone as-of, one line) draws no lead above its one line, so "as of 1850" shows once.
Do: add an opt-in flag on `PVProvenanceSheetContent.Shown` (e.g. `leadAboveList`). When it is set and `listedValues` has more than one line, `PVProvenanceValueList` draws the lead in the value font, then the lines. `ReconciledValueRowModel.spokenValue` then speaks "lead; line; line…" (folded as today). `ReconciledValueRowModel.dating` takes a parameter that sets the flag on its as-of spanning row. Only `PlaceDetailContent.periodRow` passes true. The Event Date row keeps today's drawing, because its lead is in the Event header (no board change to the Event page). Do not add a Place header line.
Check: the new and existing PlaceDetailTests and EventDetailTests pass; scripts/lint.sh PASS.

**F-2 — Delete the dead dating keys from `SeededPropertyKey`** (from MNT-1, CON-1)
Files: `macos/App/Platform/ConclusionVocabulary.swift`, plan Landed note (Deletes).
Do: remove `startDate` and `endDate`. Check that the swift vocabulary parity test still passes. Add both to the Landed note's deletes.
Check: `rg -n "SeededPropertyKey\.(startDate|endDate)" macos` prints nothing; scripts/lint.sh PASS.

**F-3 — Dating comments name every dated kind** (from MNT-2, UX-2, CON-2)
Files: `core/database/conclusionsummaries/events.go` (`DatingRole`, `DatingProperty`), `macos/App/Platform/DateRowDisplay.swift` (type doc, `Role`, `line(dating:)`), `macos/App/Platform/L10n.swift` and `Localizable.xcstrings` comment for `conclusions.place.emptyPeriod` (kept in step), `macos/ProvenenciaTests/EventDetailTests.swift:41`.
Do: reword them to "a dating (an event, a membership or a place)". The empty-period comment should say it is shown when a Place has no start, end or as-of recorded. The test comment should name `vocabkey.DatingKeysOf`'s Event row. Optionally move `DatingRole`/`DatingProperty` out of `events.go` into a dating file in the same package.
Check: `rg -n -i "event's dating" core/database/conclusionsummaries macos/App/Platform/DateRowDisplay.swift` prints nothing; scripts/lint.sh PASS.

**F-4 — `vocabkey` owns a missing dating row and the four-key list** (from MNT-3)
Files: `core/vocabkey` (the dating table), `core/database/conclusionsummaries/compose.go` (`datingKeys`, `datingOf`, `datingPropertiesByKind`), `core/database/grapheventtitles/grapheventtitles.go:35`, `core/matchregistry/subject.go:11`, the subjectvocab `TestDatingKeysAreBound`.
Failing test first: a `vocabkey` test showing that `MustDatingKeysOf` panics on a kind with no row and returns the row for Event, Membership and Place.
Do: add `vocabkey.MustDatingKeysOf(kind)` for package-level static readers. Use it in `conclusionsummaries.datingKeys` (replacing the local panic), `grapheventtitles` and `matchregistry/subject.go` (no more `_` discard). `HandleDating` keeps returning its error for runtime kinds. Add a `DatingKeys.All()` (or similarly named) method that returns the four keys in table order, skipping empty ones if that is what the readers need. Use it wherever the four keys are written out by hand (`datingOf`, `datingPropertiesByKind`, the grapheventtitles filter, `TestDatingKeysAreBound`).
Check: `rg -n "DatingKeysOf\(" core` shows no `, _ =` discards; `go test ./core/...` for the touched packages; scripts/lint.sh PASS.

**F-5 — `TestEventDatingProperties` reads the display table** (from MNT-4, CON-3)
Files: `core/database/conclusionsummaries/conclusionsummaries_test.go:605`.
Do: build the expected keys from `vocabkey.DatingKeysOf(vocabkey.Event)` (or F-4's helper), and drop the `matchregistry` import if nothing else uses it.
Check: `rg -n "EventPeriod\(\)" core/database/conclusionsummaries` prints nothing; the test passes; scripts/lint.sh PASS.

## Round 1 — fix
Head `ec5b44a43`. Lint PASS. F-1 to F-5 done, one commit each. The F-1 and F-4 tests were written first but not run red on their own: before the fix they could only fail to compile on symbols that did not exist yet. F-4: `datingOf` and `datingPropertiesByKind` keep their key lines, because each key there pairs with its role. `All()` replaces the hand-written lists in `grapheventtitles` and `TestDatingKeysAreBound`. F-3's optional file move was not done.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: UX (UX-1), MNT (MNT-1). Scope `cea01fb54...ec5b44a43`.

| ID | Lens | Result |
| --- | --- | --- |
| UX-1 | UX | Resolved: `PVProvenanceValueList` draws the lead above more than one line when `leadAboveList` is set; `spokenValue` speaks the lead first; only `PlaceDetailContent.periodRow` opts in |
| MNT-1 | MNT | Resolved: both keys removed; `rg` finds none |
| MNT-2, MNT-3, MNT-4 | MNT | Resolved (MNT round-2 read, and the orchestrator read the commits) |

No new blockers. Logged (below blocker, MNT round 2): `leadAboveList` on the shared `dating` has one caller (the shape F-1 asked for) · the "more than one line" test is in both `PVProvenanceParts.swift:108` and `spokenValue` · `datingPropertiesByKind`'s `list` closure still drops empty keys, which `All()` also does.

No Fix plan 2. Merged `origin/main` (6 docs-only commits) at `eaf65a516`.

## Result
Gate: full PASS at `eaf65a516` (perf included) · open: none · follow-ups: none · to user: none

## Cost
Plan: 5,495 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 332k |
| 1 | CON | opus | 147k |
| 1 | MNT | opus | 112k |
| 1 | UX | opus | 86k |
| 1 | SEC+PRF | opus | 88k |
| 1 fix | implementer | default | 108k |
| 2 | UX | opus | 37k |
| 2 | MNT | opus | 50k |
| | **Total** | | **960k** |
