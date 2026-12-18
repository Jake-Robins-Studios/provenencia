# Review — S19-20 Arrows move a card

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None. The user answered four product calls before the plan was written (2026-12-18): the move is modeless (no Return to drop, no Escape to cancel); a mouse drag takes the board's lifted look too; with a card focused the arrows move it alone, else the selection as today; Shift steps by the card's own width or height.

## Writer's own calls

- The focus ring stays on a moving card, though panel 4 draws none (D-8).
- The run's quiet time is 1 s (`runSettle`).
- With no focus, Shift-arrows move the selection by the largest card's step (D-4).
- Only a focused-card run is announced to VoiceOver; a selection run is silent (D-9).
- The camera's reveal for a move runs one main-actor turn later, after the hit targets are republished (D-7).
- Quitting within a second of the last press loses that run's write (Out).
- Lifted alpha is the board's 0.82 (its note says "about 80%").

## Round 1

### X-1 · blocker · How T-2's 10 ms settle reaches the writer
`EvidenceGraphModel.init` builds `positions` itself; the plan gave tests no way to pass the settle.
**Answer:** Fixed — D-11: `positionSettle:` on the model's init, which `makeModel` and `focusGraphModel` take.

### X-2 · blocker · `isPlaced: { [weak self] … }` cannot be written inside `EvidenceGraphModel.init`
**Answer:** Fixed — D-11: `isPlaced` is a writer `var`, set as the last line of the model's init.

### X-3 · blocker · What D-9 means by the card's title
**Answer:** Fixed with M-2 — `EvidenceCardText.spokenName`, read from `displayText`.

### X-4 · major · A no-op move still starts a run
**Answer:** Fixed — D-2: a clamped move with no cell change is dropped; the key is handled and starts nothing. T-4 covers it.

### X-5 · major · The camera reveal may read a stale hit target
**Answer:** Fixed — D-7: the counter is bumped after the patch, and the reveal runs on the next main-actor turn. Stop condition added.

### X-6 · major · What counts as "a run of other cards"
**Answer:** Fixed — D-5: an equal card set extends the run; any other set ends it first.

### X-7 · major · The quiet timer's edges
**Answer:** Fixed — D-12, reshaped by M-3: the timer is the newest `lastWrite`; `endRun()` cancels it and sets `lastWrite` to the immediate persist.

### X-8 · major · "Lifted" also changes the border
**Answer:** Fixed — D-8 keeps today's dragging ring (1 pt Subject, 2 pt connection), as the user's "one look for both" implies.

### X-9 · minor · Mid-run states the plan leaves open
**Answer:** Fixed — D-5 says a click, a sheet or a selection change ends the run by the quiet time; § 6 says every key but an arrow ends it, before the switch.

### X-10 · minor · Wording and paths
**Answer:** Fixed — `completed.md`'s full path; T-3 selects with Space before Escape; STEP-2's check. AC-2.10 stays a Manual check (it needs navigation in the app).

### X-11 · minor · Tests row names `groupModel()` beside the generation tests
**Answer:** Fixed — the Tests row names each where it is.

### M-1 · blocker · The model can already measure a card's painted size
`applyRequestedSubject()` builds a resting card and reads `EvidenceCardShape(card:).hitMap.cardFrame(origin:)`.
**Answer:** Fixed — D-10 is now `restingCardFrame(id:)`, extracted from it. The layout store stays in the document; the per-kind fallback is gone; T-4 is built from fixture cards.

### M-2 · blocker · D-9's "card title" repeats a naming rule in `EvidenceCardText`
**Answer:** Fixed — `EvidenceCardText.spokenName`; `deleteActionName` reads it (D-9).

### M-3 · major · `runEnd` is a second awaited handle only tests use
**Answer:** Fixed — D-12: the timer is the newest `lastWrite`; `runEnd` is gone.

### M-4 · major · `isDragging` would also mean "a keyboard run"
**Answer:** Fixed — D-8 renames it `isLifted` (and `cardShadow`'s `lifted:`); the DoD sweeps the old names.

### M-5 · minor · `endCardMoveRun()` only forwards; `.onDisappear` gains a second call
**Answer:** Fixed — `leaveCards()` disarms and ends the run; the key sites call `positions.endRun()`; `beginGroupDrag` makes no call, since `patchAndPersist` ends the run first.

### M-6 · minor · D-6's rejected alternative rests on a false count
**Answer:** Fixed — D-6: `.arrow` gains `stride: .cell | .item`; one arm.

### M-7 · minor · A second announcement seam with a different signature
**Answer:** Fixed — D-11: the model's `announce` has the entry controller's signature and is passed to it.

### M-8 · minor · "Next adds" claims a reuse the map does not describe
**Answer:** Fixed — Next adds names S19-21's preview target in the `.arrow` arm.

## Round 2

### M-9 · blocker · The run's quiet timer is a hand-rolled timer beside `LatestCall`
`docs/macos-client-patterns.md` §2: a timer a restart or cancel drops holds a `LatestCall`, with a `ManualSleep` in tests.
**Answer:** Fixed — D-12: the writer holds `quiet: LatestCall`; D-11: `positionSleep:` replaces the settle duration; T-2 fires the `ManualSleep`. The reviewer's below-blocker note on D-7 was taken too: the reveal handler calls `publishHitTargets()` first, with no main-actor hop.

### X-12 · blocker · Where D-7's reveal and D-9's announcement are decided
**Answer:** Fixed — `KeyEffect.followsFocus`; `moveSubjects(_:followsFocus:)` is the one site, and a run starts when `runIDs` differs from the moves' ids (D-7, D-9).

### X-13 · blocker · The `isDragging` rename reaches test files STEP-6 did not list
**Answer:** Fixed — STEP-6 lists `EvidenceGraphModelTests.swift` and `EvidenceCardLiveRowHostedTests.swift`; the sweep covers `macos/`.

### X-14 · major · `focusGraphModel` builds through `entryGraphModel`
**Answer:** Fixed — D-11 and STEP-4 add `EvidenceCardEntryFixtures.swift`, with a defaulted parameter.

### X-15 · major · An empty `endRun()` and T-2's ordering case
**Answer:** Fixed — D-12 already leaves `lastWrite` alone for an empty run; T-2 captures `lastWrite` between the two writes.

### X-16 · minor · T-4 "a tool armed"
**Answer:** Fixed — Place armed is unhandled; Select armed moves.

### X-17 · minor · The shape of `announce`
**Answer:** Fixed — D-11 gives its declaration, default and how `entry` calls it.

### X-18 · minor · Which tests take the short settle
**Answer:** Fixed — STEP-4 lists every `moveSubjects` caller by file and line.

### X-19 · major · D-7's deferral has no check
**Answer:** Fixed — by M-9's note: no deferral; `publishHitTargets()` runs before the reveal.

Notes: D-5 compares each card's last `to` with its run start; STEP-4 makes the writer `@Observable`. Both written in.

## Cost

Plan: 4,516 words at round 1, 5,040 after round 2's fixes, trimmed to 4,947 at the verdict (9.5% growth).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 162k |
| 1 | executability | sonnet | 132k |
| 2 | maintainability | opus | 136k |
| 2 | executability | sonnet | 136k |
