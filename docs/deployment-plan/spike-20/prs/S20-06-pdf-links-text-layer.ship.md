# Ship log — S20-06 A PDF's links are checked and its text is read off the main thread

**Plan:** [`S20-06-pdf-links-text-layer.md`](S20-06-pdf-links-text-layer.md) · **Branch:** `s20-06-pdf-links-text-layer` · **PR:** #1235
**State:** ready

## Round 0 — implement
Head `2925858fe`. Lint PASS. Report deviations: STEP-4 and STEP-5 in one commit (shared files); version commit also carries the skill, rule and doc edits; plan Status `Landed in #1235 (2026-12-10)` (check-plan-docs rejects `Landed #N`); `writeTextPDF` has no nil-data failure path; T-7 uses `objects/ab/cd/…` paths since `ProjectFiles.objectURL` refuses a bare name; `CitationAutoTranscribeTests.scannedPDFDisablesPaste` gained `settleTextLayer()` (not named in the plan). Manual check not run (needs the user).

## Round 1 — review
Gate (beside review): FAIL xcode-test → GATE-1. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers RUN for all four). CON's first run returned after reading only the skill (2 tool uses); re-dispatched fresh.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass()`: `Expectation failed: chosen < onePass * 2 + 5` | Rejected for this PR; Follow-up | Test and `CatalogListRows` untouched by the diff. Run alone at `2925858fe`: one pass 25.3 ms, chosen 36.2 ms, ceiling 55.7 ms → PASS. It failed while four reviewers ran targeted tests on the Mac. Step 8's full gate runs alone and confirms. Follow-up: Swift timing ratios in `xcode-test` still check time under load; the Batch 8 rule ("time is checked once, alone") covers only Go after S20-23 |
| UX-1 (+ MNT outside-lens) | UX | major | On a scan, Find's field is enabled until the late text-layer answer, then disables under focus and the note changes silently | Fix now → F-1 | verified: `CitationComposerViewerPane.swift:158` `.disabled(!viewer.findHasTextLayer)`; note `Text(verbatim:)` at :189 has no `pvAnnounce`; flag stays `true` while pending (D-11). The pending state is D-11/D-12's choice and stays; the silent flip is new in this PR. Composer freeze: a regression this PR adds, fixed in place |
| UX-2 | UX | minor | Paste hint reads "select text…" on a scan until the answer | Fix now (manual-check line) | D-11/D-12 accept the pending `true`; reviewer's fix is a manual-check line. Added to the PR body's manual check |
| MNT-1 | MNT | minor | `urlshape` has two exported names (`OpenHref`, `Href`) for one rule | Fix now → F-2 | verified: `rg 'OpenHref\(' --type go` outside tests hits only `Href`'s body. Same-pass: this PR added `Href` |
| CON-1 | CON | minor | T-10's `unload()` assertion cannot fail; T-9 proves D-12's re-run only on the late path | Fix now → F-3 | verified: `clearLoaded` → `resetFindSession` sets `findHasTextLayer = true`; `settleTextLayer()` ran before `unload()` |
| CON-2 | CON | minor | Manual-check PDFs (`links.pdf`, `scan-2000.pdf`) not made | Fix now → F-4 | Plan §10 names them; PR body says not generated |
| UX outside (PRF) | PRF | — | While pending on a scan, each Find keystroke runs `findString` on the main actor | Rejected | Plan Reach row "Find open while the answer is pending — searches as today (D-12)"; before this PR the main actor also read every page at Find open |
| SEC+PRF / UX outside (SEC) | SEC | — | Unconfirmed whether VoiceOver press or a right-click "Open Link" on a PDF link skips `pdfViewWillClick(onLink:with:)` | Fix now (manual-check lines) | Not settleable from code; added to manual check 2. A bypass found there is the plan's §11 stop |

Nits (logged): `MNT-2 · core/urlshape/urlshape.go:65 · Href's doc comment says it serves only links in documents the app did not write; sourcemetadata also calls it` (rides F-2: stale comment in a file this PR changes) · `MNT-3 · ArtifactViewerModel.swift:226 · extract startTextLayerCheck(source:) from applyLoaded`

### Fix plan 1

**F-1 — Speak the no-text-layer note when the late answer turns Find off** (from UX-1)
Files: `macos/App/Features/CitationComposer/CitationComposerViewerPane.swift`. Skill: `add-ui-component` (use the kit's announce, no new control).
Failing test first: none reaches a view modifier; the manual check covers it.
Do: on the find row, add `.pvAnnounce(viewer.findHasTextLayer ? nil : <the no-text-layer note string the model's `findStatusNote` shows for `.noTextLayer`>, trigger: viewer.findHasTextLayer)` from `DesignSystem/Components/Announce/PVAnnounce.swift`, so the note is spoken when the flag flips to `false`, not on appear. Do not change D-11/D-12 behavior, the field's `.disabled`, or focus handling (focus is left to AppKit; Esc still reaches Done's `.cancelAction` — a call made in review).
Check: scripts/lint.sh PASS; Xcode builds (`scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactViewerModelTests`).

**F-2 — One exported name for the open-href rule** (from MNT-1, MNT-2)
Files: `core/urlshape/urlshape.go`, `core/urlshape/urlshape_test.go`, and every guidance line that names `urlshape.OpenHref` (`.cursor/rules/macos-client.mdc`, `docs/application-stack.md`, `.agents/skills/review-pr/lenses/security.md`, `.agents/skills/add-ffi-handler`, the spike map's working rules).
Failing test first: none (rename).
Do: unexport `OpenHref` → `openHref`; `TestOpenHref` keeps its cases (same package). Point every guidance mention at `urlshape.Href`. Rewrite `Href`'s doc comment to say it serves both a stored metadata value's link and a link in a document the app did not write.
Check: `rg -n "urlshape\.OpenHref|\bOpenHref\(" --type go core api` prints only `openHref` hits and the `WorkspaceEntry.OpenHref()` methods; `rg -n "urlshape.OpenHref" .agents .cursor docs` prints nothing outside `docs/deployment-plan/archive`; scripts/lint.sh PASS (guidance-names); `scripts/test.sh go ./core/urlshape ./core/database/sourcemetadata ./api/ffi/handlers` PASS.

**F-3 — T-10 unloads while the check is pending; T-9 says what it proves** (from CON-1)
Files: `macos/ProvenenciaTests/ArtifactViewerModelTests.swift`.
Do: add `unloadDropsThePendingAnswer`: load a blank PDF (use a page count large enough that the check is still running, e.g. `writeBlankPDF(pageCount: 200)`), call `model.unload()` with no settle, then `await model.settleTextLayer()` and `#expect(model.findHasTextLayer)`. Confirm it fails red when `clearLoaded` stops calling `textLayerCall.cancel()` (revert after). On T-9, a one-line comment that it proves D-12's re-run on the late-answer path, and give it the same larger blank PDF so that path is the usual one.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactViewerModelTests` PASS; scripts/lint.sh PASS.

**F-4 — Make the manual-check PDFs** (from CON-2)
Files: none committed.
Do: run the plan §10 one-off writer (a temporary `@Test` using `ArtifactFileFixtures.linkedPDFDocument(urls:)` with a web address and `file:///Applications/Calculator.app`, and `blankPDFDocument(pageCount: 2000)`), writing `links.pdf` and `scan-2000.pdf` to `~/Desktop`. Delete the temporary test before committing; report both paths.
Check: `ls -la ~/Desktop/links.pdf ~/Desktop/scan-2000.pdf`; `git status` shows no stray test file.

## Round 1 — fix
Head `8b74f42ff`. Lint PASS. F-1 `27ba01a62`, F-2 `7c96d6cb7`, F-3 `8b74f42ff` (red with `textLayerCall.cancel()` removed, green restored), F-4 made `~/Desktop/links.pdf` and `~/Desktop/scan-2000.pdf` (not committed). Deviation: F-2's sweep also repointed comments in `engine.proto` and both generated files (comment-only, hand-matched to the `.proto`), `sourcemetadata.go`, `GenealogyStore.swift`, `ideas/workflow-token-reduction.md`, and the map's Batch 1/4 rules.
Read by the orchestrator: MNT-1/MNT-2 **Resolved** (`OpenHref` unexported; `Href` comment covers both callers). CON-1 **Resolved** (`unloadDropsThePendingAnswer`; T-9 on 200 pages with a comment). CON-2 **Resolved** (both PDFs on the Desktop).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: UX (UX-1 was the only Fix-now major). Scope `2925858fe...8b74f42ff`.

UX-1 **Resolved**: `pvAnnounce(…, trigger: findHasTextLayer)` speaks only the true→false flip, with the visible note's string; D-11/D-12, `.disabled` and focus unchanged. No new findings. No Fix plan 2.

## Result
Merged `origin/main` @ `ac675ca5d` (docs only). Full gate PASS at `f1676cb65` (go-perf ran, xcode-test PASS alone — GATE-1's test passed). Open: none · follow-ups: GATE-1 (Swift timing ratios in `xcode-test` check time under load) → spike map S20-28 (user, 2026-12-10) · to user: — · calls made in review: focus left to AppKit when Find's field is disabled under focus.

## Cost
Plan: 4,829 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 169k |
| 1 | CON (stalled, no review) | opus | 16k |
| 1 | CON | opus | 109k |
| 1 | MNT | opus | 79k |
| 1 | UX | opus | 61k |
| 1 | SEC+PRF | opus | 68k |
| 1 | implementer (fix) | sonnet | 96k |
| 2 | UX | opus | 33k |
| | **Total** | | **631k** |
