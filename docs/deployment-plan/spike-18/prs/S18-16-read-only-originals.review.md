# Review — S18-16 Stored originals are read-only, and Open uses a copy

**Verdict:** Fits — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- D-1: objects are `0400` (owner-only, as `0600` was, less write), not `0444`.
- D-2: a `Chmod` error does not fail the install (exFAT), as a directory-sync error does not.
- D-3: a fresh `<UUID>` folder per Open, keeping the object's hash name; a second Open of the same file opens a second window in Preview.
- D-4: clone first, data-only copy on another volume; neither follows a link swapped in after the path check.
- The map's scope entry pointed at `artifact-file-storage.md`, which is a pointer; it now names `source-layer-data-model.md`.

## Round 1

### X-1 · blocker · `completed.md` has no path
STEP-6 and the DoD named `completed.md` and `deployment-plan.md` bare.
**Answer:** Fixed — STEP-6 Files gives `docs/deployment-plan/spike-18/completed.md` (top, its style, PR link once open) and the map path.

### X-2 · major · STEP-2's grep check cannot show what the plan says
**Answer:** Fixed — STEP-2 names the two store-installed tamper sites and the direct-write sites that stay `0644`; the check is the suite run as a non-root user.

### X-3 · blocker · D-5 and AC-1.7 disagree on read failures
**Answer:** Fixed — D-5: `ELOOP`, `ENOENT` or a non-regular source is `.missing`; `EACCES`, `EEXIST` and a failed copy or chmod are `.notOpened`. T-5 adds a missing path.

### X-4 · major · Copy folder permissions and `fcopyfile` handling unspecified
**Answer:** Fixed — D-3: folders `0700`; D-5: descriptors closed on every path; T-4 asserts the folder mode.

### X-5 · major · Non-`ObjectRefusal` errors from the detached copy
**Answer:** Fixed — D-6 and §6 macOS: the copy sits in the existing `do`/`catch`; the new statics are nonisolated like `objectURL`.

### X-6 · major · Delegate's `openedCopies` default may not compile
**Answer:** Fixed — §6 macOS: stored default, `lazy var` only if the build refuses it (`ProjectFiles` is not actor-isolated).

### X-7 · minor · The existing launch test would delete the real folder
**Answer:** Fixed — STEP-4: `launchTurnsOffWindowTabs` sets `openedCopies` to a temp folder.

### X-8 · minor · Edges left to guesswork
**Answer:** Declined — each point is already answered (fresh folder per Open; manual-only unlock in AC-1.2; old objects until D-9; `go.mod` is go 1.27, `os.Root.Chmod` exists).

### M-1 · major · Docs and rules that describe Open become false
`docs/application-stack.md:204`, `.cursor/rules/macos-client.mdc:21`, `.agents/skills/review-pr/lenses/security.md:23`.
**Answer:** Fixed — all three in STEP-6 Files and Do.

### M-2 · major · `copyForOpening` is a second Swift mirror of `openRegular`, unlisted
**Answer:** Fixed — Codebase fit names `openRegular` and `objectRefusal`; §6 macOS updates both cross-references; STEP-3 edits the Go comment.

### M-3 · major · Scale says None, but each Open makes a full copy kept until quit
**Answer:** Fixed — §6 Scale states N Opens × size up to 512 MiB; D-4 clones with `fclonefileat` from the checked descriptor and falls back to `copyDescriptor`; T-6 tests the fallback.

### M-4 · minor · `removeOpenedCopies(in:)` and `fileManager:` add nothing
**Answer:** Fixed — the delegate has one private `removeOpenedCopies()`; the `fileManager:` parameters and the old T-6 are gone; T-7 covers a missing folder.

### M-5 · minor · Tests hand-manage folders instead of `TempFolders`
**Answer:** Fixed — STEP-3 and STEP-4 mark the suites `.tempFolders` and use `TempFolders.makeFolder()`.

### M-6 · nit · Facts stated twice
**Answer:** Fixed — D-8 no longer restates the property; the Reach row points at Edges.

## Round 2

Maintainability: every round-1 answer holds; no new finding. Verdict Fits. Logged below blocker: `ProjectFilesTests` will mix `TempFolders` and `ArtifactFileFixtures.uniqueProjectDir()`.

Executability: every Current state row true; Ready with changes.

### X-9 · major · Which clone failures fall back is not said
**Answer:** Fixed — D-4: fall back on `ENOTSUP` or `EXDEV`; every other errno maps by D-5.

### X-10 · minor · `copyDescriptor` and folder setup half specified
**Answer:** Fixed — §6 macOS gives the signature, who makes the folders (`0700`, an existing parent left alone) and the `O_DIRECTORY` open.

### X-11 · minor · Delegate default
**Answer:** Fixed — §6 macOS: a stored property; `openedCopiesDirectory` is nonisolated.

### X-12 · minor · Small edges
**Answer:** Fixed — STEP-5 names all four `MARKETING_VERSION` lines; STEP-6 adds the PR link in a later commit; T-4 and T-6 name their fixtures. T-3's path is `Result.RelPath`, as the reviewer found.

## Cost

Plan: 3,557 words at round 1, 3,911 at the verdict (+10%, within the budget of about 4,500).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 144k |
| 1 | executability | sonnet | 122k |
| 2 | maintainability | opus | 145k |
| 2 | executability | sonnet | 121k |
