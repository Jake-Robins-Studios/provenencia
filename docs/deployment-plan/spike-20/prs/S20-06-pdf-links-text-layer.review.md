# Review — S20-06 A PDF's links are checked and its text is read off the main thread

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None.

## Writer's own calls
- A new stateless RPC, `GetOpenHref`, over a new `urlshape.Href`. The map hoped to reuse the metadata path, but Go computes a metadata href with its read, and a PDF link is known only at click time. A Swift copy of `urlshape` was refused (working rule, Batch 4).
- `ArtifactViewerModel` takes the store in its constructor; the composer changes one line (the composer rule's own exception).
- A remote go-to (a link to another PDF on disk) is dropped with the other non-web links.
- `load` does not wait for the text-layer answer; Find open on a scan may read "no matches" for a moment before the "no text layer" note.
- Version: the next minor (a new RPC, per `docs/versioning.md`).
- The viewer tests reuse `ArtifactFileFixtures`' writers instead of moving their private copies; one text-PDF writer replaces two.

## Round 1

### M-1 · blocker · The text-layer check adds a second way to open a background copy of the viewer's PDF
`ArtifactRegionCrop.pageBox(source:pageIndex:region:)` already opens a task-owned `PDFDocument` from the `ArtifactViewerSource`, re-checking the object through `ProjectFiles.objectURL`. The plan's URL-keyed `documentHasTextLayer(at:)` was a second opener without the re-check.
**Answer:** Fixed — D-9: `ArtifactViewerSource.taskOwnedPDF()` is the one opener; `pageBox` and `documentHasTextLayer(source:)` use it; `applyLoaded` keeps its signature. Codebase fit, Deletes, STEP-5.

### M-2 · major · `linkToOpen` would be the third copy of "engine href to `URL?`"
**Answer:** Fixed — `URL(engineHref:)` in `GenealogyStore.swift`; both metadata `openURL`s and D-6 use it.

### M-3 · major · The rule and doc this plan relies on still name only metadata links
**Answer:** Fixed — STEP-6 rewrites the link sentence in `.cursor/rules/macos-client.mdc` and `docs/application-stack.md`; the DoD sweeps the old sentences.

### M-4 · minor · "OpenHref, or empty on error" is written twice in Go
**Answer:** Fixed — `urlshape.Href` (D-1, Go core, T-0); `sourcemetadata.openHref` and the handler call it.

### M-5 · minor · The `add-ffi-handler` update goes in the wrong line
**Answer:** Fixed — STEP-6 widens the "Identity-only RPCs" line instead.

### M-6 · nit · Fake seed name
**Answer:** Fixed — `openHrefByAddress`.

### X-1 · major · Checks cannot run on Linux
**Answer:** Declined — every Spike 20 plan's checks run `scripts/test.sh swift` and `scripts/gate.sh`, which need Xcode; `ship-pr` runs the implementer where the gate runs. The dry run had no Mac; the implementer does.

### X-2 · major · Version bump contradicts `docs/versioning.md`; no step does it
**Answer:** Fixed — header and DoD say the next minor; STEP-6 bumps `VERSION`, `core/version.go` and `MARKETING_VERSION`.

### X-3 · major · T-1 would pass vacuously for the refusals
**Answer:** Fixed — T-1 rows are `exact: true`, named, with `raw: []byte{0xff, 0xff, 0xff, 0xff}`.

### X-4 · major · Hosted-window tests underspecified
**Answer:** Fixed — STEP-3 gives the suite attributes and the annotation layout; T-4–T-6 say how each annotation is found, T-5's constructor, and T-6's window and `waitUntil`.

### X-5 · major · The delegate contract is assumed
**Answer:** Fixed — the macOS table quotes both signatures; D-2 states PDFKit's contract (it opens a link itself only when the delegate does not implement the method). The on-Mac proof stays Manual check 2 with its stop condition: an agent cannot watch the system open a link.

### X-6 · minor · The composer's `artifactViewer` is a property initializer
**Answer:** Fixed — STEP-4 says the declaration loses its initializer and is assigned after `self.store`.

### X-7 · minor · Required or optional `onOpenLink`
**Answer:** Fixed — optional with `nil` default; `Coordinator.init` unchanged.

### X-8 · minor · Text-layer apply path leaves edges
**Answer:** Fixed — D-11 (`start`, `true` while pending, `clearLoaded` cancels for any kind), D-12 (`.success(false)` only; `.failure` changes nothing), D-10 (an unopenable copy answers false).

### X-9 · minor · The text writer move leaves details open
**Answer:** Fixed — D-14: throws on nil data; `String` paths; writing tests gain `throws`. `drawingHoldsPasteTranscription` installs its selection by hand and does not read the page's text, so the new page is enough.

### X-10 · minor · Out line defers a known leak in new code
**Answer:** Fixed — D-10: the check is a `nonisolated async` child task that stops on `Task.isCancelled`; the Out row is gone; T-7 covers a cancelled call.

### X-11 · minor · The vocabulary test reads `GenealogyStore.swift`
**Answer:** Fixed — STEP-2's check runs `scripts/test.sh go ./api/ffi/`.

### X-12 · minor · Manual check preparation is vague
**Answer:** Fixed — a temporary `@Test` writes both files to `~/Desktop` and is deleted before commit; a real scanned book serves for step 4.

### X-13 · nit · Generated paths
**Answer:** Fixed — STEP-1 names them.

## Cost
Plan: 4,309 words at round 1, 4,829 at the verdict (12% growth: the round-2 blocker fix and the dry run's missing specifics; trimmed once after round 1).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 170k |
| 1 | executability | sonnet | 135k |

## Round 2 — executability (sonnet, 128k tokens): Ready with changes

### X-14 · major · T-7's cancelled-call row cannot fail
**Answer:** Fixed — T-7's cancelled case runs over the text PDF.

### X-15 · minor · D-11 does not say what happens when `self.source` is nil
**Answer:** Fixed — D-11: nil starts nothing.

### X-16 · minor · STEP-6 names no version, and the project file has four `MARKETING_VERSION` lines
**Answer:** Fixed — STEP-6 names 0.78.0 (or the next minor at `main`) and every line.

### X-17 · minor · T-10's closing assertion does not prove a stale answer is dropped
**Answer:** Logged — T-10 proves the newer answer wins; `LatestCall` drops an older result by construction.

### X-18 · nit · `pdfHost` wiring
**Answer:** Logged.

## Round 2 — maintainability (opus, 151k tokens): Fits with changes

Round-1 answers M-1 to M-5 checked against the code and hold.

### M-7 · blocker · D-10 adds a second way off the main actor, unguarded
Every off-main job in `macos/App` uses `Task.detached` (8 sites); a `nonisolated async` function would be the first, and a build setting (`NonisolatedNonsendingByDefault`) would move the read back onto main with every test green. "As a child task" was also wrong.
**Answer:** Fixed — D-10: the read is synchronous, run in `Task.detached` under `withTaskCancellationHandler` (cancelling the call cancels the loop), and starts with `dispatchPrecondition(condition: .notOnQueue(.main))`, so T-7 (which calls it off main) and every load fail if it ever runs on main. AC-2.1 is now held by a check. The Stop condition about the build setting is gone.

### Notes (not blockers)
- D-9 overstated "one opener": `load` keeps its own, since it tells a missing file from an unreadable one. **Fixed** — D-9 says so.
- `taskOwnedPDF` in `ArtifactViewerKind.swift` would add PDFKit and I/O to a pure value file. **Fixed** — it is `ArtifactViewerModel.taskOwnedPDF(_:)`, beside the text check.
- `urlshape.OpenHref` keeps one production caller (`Href`). **Logged** — it is the rule's name in `urlshape_test.go` and in every doc that cites it; renaming it is churn this PR does not need.

## Verdict
No open blocker; no To user item. M-7's fix was not re-reviewed (two rounds is the cap); it follows the reviewer's option (a) and the `load` precedent.
