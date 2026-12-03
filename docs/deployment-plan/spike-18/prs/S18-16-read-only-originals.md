# S18-16 — Stored originals are read-only, and Open uses a copy

**Status:** Landed in #1117 (2026-12-02)
**Spike / slice:** Spike 18 · Batch 5 — Files
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Open shows the same app and the same refusal messages; only which file it hands over changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-16-read-only-originals`
**Version bump:** patch, 0.65.0 → 0.65.1 — a bugfix with no RPC or schema change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** [audit H3](../app-audit.md#h3--stored-originals-can-be-edited-in-place); working rules "(Batch 5) Stored originals are read-only, and Open uses a copy" and "No migration carries stored data"; [`source-layer-data-model.md` § Content-addressed storage](../../../source-layer-data-model.md#content-addressed-storage)
**Planned:** 2026-12-03 against `main` @ `2cf15a6`
**Landed:** the version bump is 0.65.2 → 0.65.3, not 0.65.0 → 0.65.1, because main was at 0.65.2 when the PR branched. Each `<UUID>` folder is locked 0500 after the copy (user, review UX-1), superseding D-3's 0700 for the inner folder. A copy's Finder info is dropped, since it can mark an alias. Otherwise as planned.
**Review:** [`S18-16-read-only-originals.review.md`](S18-16-read-only-originals.review.md) — Fits / Ready with changes, 2 rounds

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

An Artifact's Open hands the stored, content-addressed original in objects/ to Preview or Word. Preview saves a rotation or markup back into it, so the bytes stop matching the checksum in the name and the `files` row, for every Artifact that shares the File, and the thumbnail read refuses it as corrupt on every load. After this PR a new object is installed read-only (`0400`), and Open hands the other app a read-only copy in a temporary folder outside the project; the copies are removed when the app launches and when it quits. Existing objects are not migrated: the PR body gives a one-off `chmod` for the dogfood project.

**Why now.** Audit H3, kept in Batch 5 (user, 2026-12-01). A corrupted original is lost evidence.

**What stays.** Which app opens a file (by its type, `ProjectFiles.openingApplication`), every refusal and its message, the object path rules, and how thumbnails and the viewer read objects (in place, through `ProjectFiles.objectURL`).

## 2. User stories

**US-1.** As a researcher, when I open an image Artifact and rotate it in Preview, the stored original stays as it was, so my evidence and its thumbnail are never changed from outside.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Open on an Artifact whose object is `objects/24/a9/24a9….png` | The app is handed `…/provenencia-opened/<uuid>/24a9….png` in the user's temporary folder, not the object; its bytes equal the object's and its mode is `0400` |
| AC-1.2 | Rotate the opened image in Preview, close the window (unlocking the copy if Preview asks) | `shasum -a 256` of the stored object still equals its name |
| AC-1.3 | A file imported or attached after this PR | Its object's mode is `0400` |
| AC-1.4 | Attach the same file again to another Artifact, over a `0400` object | The attach succeeds and reuses the object (`wrote` false), mode still `0400` |
| AC-1.5 | An object that no longer matches its name (mode `0400`), then the same bytes imported again | The object is replaced with the right bytes, mode `0400` |
| AC-1.6 | Quit the app, or launch it | `provenencia-opened` in the temporary folder is gone |
| AC-1.7 | Open on an object the copy step cannot read (a symlink or FIFO swapped in after the path check) | Open shows the existing "missing" message; nothing is launched |

## 3. Scope

| In | Covered by |
| --- | --- |
| `installTemp` sets the temp `0400` before the rename | STEP-1, AC-1.3, AC-1.4, AC-1.5 |
| Go tests that overwrite an installed object unlock it first | STEP-2 |
| `ProjectFiles.openObject` hands the app a read-only copy | STEP-3, AC-1.1, AC-1.2, AC-1.7 |
| The app delegate removes the copies at launch and at quit | STEP-4, AC-1.6 |
| One-off `chmod` for the dogfood project's existing objects, in the PR body | STEP-6 |
| `source-layer-data-model.md` states both rules | STEP-6 |

| Out | Home |
| --- | --- |
| A sweep of staged temps left in objects/ | not planned (dropped in the map) |
| The Swift path walk (audit's second finding in this area) | not planned (dropped in the map) |
| Naming the copy after the Artifact's original filename | not planned |
| Making existing objects read-only on open (an upgrade step) | not planned — working rule "No migration carries stored data" |
| Removing copies on Close project or Sign out | not planned — launch and quit are the working rule's two points |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Temp creation | `core/objectstore/objectstore.go` `createTempIn` | Creates the temp `0o600`; unchanged by this PR |
| Install | `core/objectstore/objectstore.go` `installTemp` | Renames the temp into place with its mode unchanged, so every object is `0600` and writable by the owner. Both `Temp.Install` and `WriteIfAbsent` go through it |
| Replace | `installTemp` | Removes a non-matching entry at the path with `root.Remove`; on Unix that works on a read-only file in a writable folder |
| Removal | `core/objectstore/objectstore.go` `RemoveObject` | `root.Remove`; works on a read-only file |
| Open | `macos/App/Platform/ProjectFiles.swift` `openObject(projectDir:relPath:launch:)` | Checks the object with `openableObjectURL`, then calls `launch` with the object's own URL — the bug |
| Launch | `ProjectFiles.launch(_:)` | Picks the app by type and calls `NSWorkspace.open`; unchanged |
| Callers | `macos/App/Features/Sources/SourceArtifactsSection.swift` `open(_:)`, `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `openSelectedFile()` | Call `openObject(projectDir:relPath:)` with the default `launch`; unchanged |
| App lifecycle | `macos/App/App/ProvenenciaApp.swift` `ProvenenciaAppDelegate` | Has `applicationWillFinishLaunching` (window tabs off) and no `applicationWillTerminate` |
| Go tests | `core/objectstore/objectstore_test.go` `TestWriteIfAbsent` "write, repeat, and replace" (line 257); `core/ingest/file_test.go` `TestFile` "rewrites corrupted object on re-ingest" (line 240) | Overwrite an installed object with `os.WriteFile`; that fails with permission denied for a non-root user once the object is `0400` |
| Go tests | `core/objectstore/objectstore_test.go` `TestTemp`, `core/ingest/file_test.go` "dedup same bytes records reuse_file" | Cover install and reuse; assert no mode |
| Swift tests | `macos/ProvenenciaTests/ProjectFilesTests.swift` `openObjectReportsNotOpenedWhenLaunchThrows`, `openObjectPassesARefusalThrough` | Call `openObject` with a throwing `launch`; with this PR they also make a copy first |
| Swift tests | `macos/ProvenenciaTests/AppLaunchTests.swift` `launchTurnsOffWindowTabs`, `quittingDelegate` | Drive the delegate directly; `replyToTerminate` is its injected hook |

**Precedent.** Off-main file work: `ArtifactRegionCrop.writeTemporaryPNG`, called through `Task.detached` in `CitationComposerModel+Depiction.swift:461`. A test hook on the delegate: `ProvenenciaAppDelegate.replyToTerminate`. A file opened without following a symlink and checked with `fstat` after the open: Go `openRegular`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | An installed object's mode is `0400`, set with `root.Chmod(tmp, 0o400)` in `installTemp` after the match check and before the rename | One place covers import, attach, staged images and thumbnails; owner-only as today, less write | `0444` — widens read to other users; chmod in `createTempIn` — the temp must stay writable while it streams |
| D-2 | A `Chmod` error is ignored, as `WriteIfAbsent` ignores a directory-sync error | A file system without permission bits (exFAT) must still import; Open's copy is the real guard | Failing the install — breaks import on such volumes |
| D-3 | Open copies the checked object into a fresh folder `provenencia-opened/<UUID>/` (both made `0700`) under `FileManager.default.temporaryDirectory`, keeping the object's file name, and launches the copy | A fresh folder per Open never touches a copy another app still holds; the name keeps the extension that picks the app | One stable copy per object — would replace a file Preview has open; the original filename — free text, needs its own sanitising (Out) |
| D-4 | `open(O_RDONLY \| O_NOFOLLOW \| O_NONBLOCK)` on the object, `fstat` requiring a regular file; then `fclonefileat(srcfd, dirfd, name, CLONE_NOFOLLOW)` and `fchmodat(dirfd, name, 0o400, AT_SYMLINK_NOFOLLOW)`; when the clone fails with `ENOTSUP` or `EXDEV` (another volume or file system), the internal `copyDescriptor(_:toDirectory:name:)`: `openat(dirfd, name, O_WRONLY \| O_CREAT \| O_EXCL, 0o400)` and `fcopyfile(…, COPYFILE_DATA)` | Both start from the checked descriptor, so a symlink or FIFO swapped in after the path check is never followed or blocked on (as Go `openRegular`); a clone on the same APFS volume costs no space. An attribute a clone carries is harmless: the app is chosen by type | `FileManager.copyItem` — copies the full bytes every time and follows its own rules on links |
| D-5 | A source open that fails with `ELOOP` or `ENOENT`, or a source that is not a regular file, is `.missing`; every other failure (`EACCES`, `EEXIST`, a failed fallback copy or chmod) is `.notOpened`. Both descriptors close on every path; a failed copy removes its `<UUID>` folder | Same refusals and messages as today (§1 What stays) | A new refusal case — would need new copy |
| D-6 | The copy runs in `Task.detached(priority: .userInitiated)` inside `openObject`'s existing `do`/`catch`, so a non-`ObjectRefusal` error is `.notOpened`; `openObject` stays `@MainActor`, the three new statics are nonisolated like `objectURL` | A large PDF copy must not stall the window | Copying on the main actor |
| D-7 | `openObject` gains `copies: URL = ProjectFiles.openedCopiesDirectory()` before `launch`; tests pass a unique folder | Tests must not race the real folder or each other | A global override |
| D-8 | `ProvenenciaAppDelegate` removes the folder with `try? FileManager.default.removeItem(at:)` in `applicationWillFinishLaunching` and in a new `applicationWillTerminate`, synchronously, through one private `removeOpenedCopies()` | Working rule: removed at launch and at quit; launch removal must finish before the first Open can make a copy; a crash leaves copies only until the next launch; an error (a folder already gone) is ignored | Removing in `applicationShouldTerminate` — a held Quit can still be cancelled |
| D-9 | The one-off for existing objects is `find "$PROJECT/objects" -mindepth 3 -type f ! -name .DS_Store -exec chmod 0400 {} +`, given in the PR body, not committed | Working rule "No migration carries stored data"; `-mindepth 3` reaches only `ab/cd/<object>`, not staged temps at the top | A committed script; an upgrade on open |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ProjectFiles.openedCopiesDirectory()` *(new)* | func | `InstallPaths` folders | `InstallPaths` holds Application Support paths that persist; this is a throwaway temp folder that belongs with Open |
| `ProjectFiles.copyForOpening(_:in:)` *(new)*, internal `copyDescriptor(_:toDirectory:name:)` *(new)* | func | Go `openRegular`; Swift `ProjectFiles.objectRefusal` | It finishes the same Swift mirror of `openRegular` at open time (`objectRefusal` is the path half); it sits next to `objectRefusal`, and both cross-references name it |
| `ProvenenciaAppDelegate.openedCopies` *(new)*, `applicationWillTerminate(_:)` *(new)*, private `removeOpenedCopies()` *(new)* | property, method | `replyToTerminate`, `applicationWillFinishLaunching` | Extends the delegate that already owns launch and quit, with the same kind of test hook |

Searched: `temporaryDirectory`, `NSTemporaryDirectory`, `copyItem`, `copyfile`, `applicationWillTerminate`, `Chmod` across `macos/App`, `core`, `api`. Tests take their folders from `TempFolders.makeFolder()` under the `.tempFolders` trait (`macos/ProvenenciaTests/TempFolders.swift`).

**Builds on.** `core/objectstore` as the one writer of objects/; `ProjectFiles` as the one Swift door to an object; the delegate's injected hooks.
**Deletes.** None — nothing becomes dead; `openObject` keeps its callers and `launch`.
**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A `0400` object reaches every reader and writer | `matches`, `openRegular`, `RemoveObject`, `installTemp` replace, `files.PurgeUnreferenced`, `derivatives` | Each only reads or unlinks (Edges). T-1, T-2, T-3 |
| A `0400` object reaches the app's readers | `ThumbnailCache`, `ArtifactViewerModel`, `ArtifactRegionCrop`, `ConclusionPictureViewer` | Read only |

### Scale

Each Open adds one copy, kept until quit: N Opens × the object's size (up to `ingest.MaxBytes`, 512 MiB). On the same APFS volume the clone (D-4) costs no space or time; on another volume it is a full copy, made off the main actor (D-6). Launch and quit remove one folder.

### Edges

- **Assumptions.** `installTemp` assumes it can replace whatever sits at the path; unlink depends on the folder's mode, not the file's (T-2). Tests that write into an installed object assume it is writable; STEP-2 unlocks first. CI may run Go tests as root, which ignores the mode, so tests assert the mode bits, never a failed write.
- **Neighbors.** Same bytes again: `matches` reads a `0400` file and skips the install (T-1). Different bytes at the path, read-only: replaced (T-2).
- **Removed inputs.** Copies removed at quit while Preview still shows one: Preview keeps its window; a save from it fails or lands in its own place, never in objects/.
- **Real data.** Objects already stored stay `0600` until the one-off `chmod` (D-9) runs.
- **Untrusted size.** None — the copy's size is the object's, bounded at import (Scale).

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/objectstore` | `installTemp`: after the match check, `_ = root.Chmod(tmp, 0o400)` (D-1, D-2). Doc comments on `installTemp`, `Temp.Install` and `WriteIfAbsent` say the object is installed read-only |

### FFI

None — no RPC changes.

### macOS

`macos/App/Platform/ProjectFiles.swift`:

```swift
/// `{temporaryDirectory}/provenencia-opened`.
static func openedCopiesDirectory() -> URL
/// Copies `object` to `{directory}/{UUID}/{object.lastPathComponent}`, mode 0400 (D-4, D-5).
static func copyForOpening(_ object: URL, in directory: URL) throws -> URL  // throws ObjectRefusal
/// The fallback copy of D-4: `srcfd` into `{dirfd}/{name}`, mode 0400.
static func copyDescriptor(_ srcfd: Int32, toDirectory dirfd: Int32, name: String) throws  // throws ObjectRefusal

@MainActor
static func openObject(
    projectDir: String,
    relPath: String,
    copies: URL = ProjectFiles.openedCopiesDirectory(),
    launch: @MainActor (URL) async throws -> Void = ProjectFiles.launch
) async -> ObjectRefusal?
```

`copyForOpening` makes `directory` (if absent) and `<UUID>` with `FileManager.createDirectory(…, attributes: [.posixPermissions: 0o700])`, leaving an existing `directory` as it is, then opens `<UUID>` with `open(O_RDONLY | O_DIRECTORY)` for the `dirfd`.

`openObject`: `openableObjectURL` as today → inside the existing `do`: `let copy = try await Task.detached(priority: .userInitiated) { try copyForOpening(url, in: copies) }.value`, then `try await launch(copy)`; the existing `catch let refusal as ObjectRefusal` / `catch` arms map the errors (D-5, D-6). The type doc on `ProjectFiles` adds: Open hands the app a copy, never the object.

`macos/App/App/ProvenenciaApp.swift` `ProvenenciaAppDelegate`: `var openedCopies: URL = ProjectFiles.openedCopiesDirectory()`, a stored property and the test hook (`openedCopiesDirectory` is nonisolated, so the default runs in `init`; `lazy var` if the build refuses it); `applicationWillFinishLaunching` and `applicationWillTerminate(_:)` *(new)* each call the private `removeOpenedCopies()`.

`core/objectstore/objectstore.go` `openRegular`'s comment names `ProjectFiles.objectURL` and `ProjectFiles.copyForOpening` as the app's mirror; `objectRefusal`'s doc says the open-time half is `copyForOpening`.

States: none new on screen.

### Strings

None — no copy changes; the refusals reuse `L10n.ObjectOpen`.

## 7. Steps

**STEP-1 — Install objects read-only**
Files: `core/objectstore/objectstore.go`, `core/objectstore/objectstore_test.go`.
Do: D-1, D-2; add T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/objectstore/` passes.

**STEP-2 — Tests unlock an object before overwriting it**
Files: `core/objectstore/objectstore_test.go` (line 257), `core/ingest/file_test.go` (line 240, and T-3).
Do: before each of these two `os.WriteFile` calls, `os.Chmod(path, 0o600)` — what the owner does when they unlock it. Add the mode assertions of T-3. These are the only tests that write into a store-installed object: `core/derivatives/thumbnail_test.go` `installSourceFile` (and its tamper case at line 284), `core/database/files/purge_test.go:40` and `core/database/artifacts/artifacts_test.go:1024` write their objects with `os.WriteFile`, which stay `0644`; the other `os.WriteFile` hits write source files outside objects/.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` passes as a non-root user (root ignores the mode; `scripts/check-pr.sh` on the Mac is that run).

**STEP-3 — Open hands the app a copy**
Files: `macos/App/Platform/ProjectFiles.swift`, `core/objectstore/objectstore.go` (comment), `macos/ProvenenciaTests/ProjectFilesTests.swift`. Skill: `add-swift-test`.
Do: the two functions, the `openObject` change and the two cross-reference comments in §6 macOS (the Go comment too); mark `ProjectFilesTests` `.tempFolders` and give existing `openObject` tests a `copies` folder from `TempFolders.makeFolder()`; add T-4 to T-6.
Check: `xcodebuild test` passes `ProjectFilesTests`.

**STEP-4 — Launch and quit remove the copies**
Files: `macos/App/App/ProvenenciaApp.swift`, `macos/ProvenenciaTests/AppLaunchTests.swift`.
Do: D-8; mark `AppLaunchTests` `.tempFolders`; add T-7; `launchTurnsOffWindowTabs` sets `openedCopies` to a `TempFolders.makeFolder()` folder so it never removes the real one.
Check: `xcodebuild test` passes `AppLaunchTests`.

**STEP-5 — Version**
Files: `VERSION`, `core/version.go`, all four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: 0.65.0 → 0.65.1 (patch), all three together.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-6 — Docs**
Files: `docs/source-layer-data-model.md` § Content-addressed storage, `docs/application-stack.md` (Read path, line 204), `.cursor/rules/macos-client.mdc` (line 21), `.agents/skills/review-pr/lenses/security.md` (Object store row: Swift reads also `copyForOpening`), `docs/deployment-plan/spike-18/completed.md` (a paragraph at the top, in its style; the PR link is added in a commit once the PR is open), `docs/deployment-plan/spike-18/deployment-plan.md` (S18-16 map row), this plan (status).
Do: in the paragraph that names `core/objectstore` and `ProjectFiles.objectURL`, add: "An object is installed read-only (`0400`). Open hands the other app a read-only copy in `provenencia-opened` in the user's temporary folder, never the object; the copies are removed when the app launches and quits." `application-stack.md` and `macos-client.mdc` each say in one clause that `openObject` hands the app a read-only copy. Then the DoD lines. The PR body carries D-9's command and its check: `find "$PROJECT/objects" -mindepth 3 -type f ! -name .DS_Store -perm -u+w | wc -l` → `0`.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-16-read-only-originals.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/objectstore/objectstore_test.go` `TestTemp` "install at a fresh path", "same bytes already stored" | Install → object mode `0400`; second install of the same bytes over it → `wrote` false, no error, mode `0400` | AC-1.3, AC-1.4, D-1 |
| T-2 | Go | `core/objectstore/objectstore_test.go` `TestWriteIfAbsent` "replaces a read-only object" *(new)* | `os.WriteFile(path, "other", 0o400)` at the object path, then `WriteIfAbsent` with the right bytes → `wrote` true, content right, mode `0400` | AC-1.5 |
| T-3 | Go | `core/ingest/file_test.go` `TestFile` "dedup same bytes records reuse_file", "rewrites corrupted object on re-ingest" | Assert the object's mode is `0400` after the first ingest, after the reuse, and after the rewrite | AC-1.3, AC-1.4, AC-1.5 |
| T-4 | Swift | `ProjectFilesTests` `openObjectLaunchesAReadOnlyCopy` *(new)* | Object `objects/ab/cd/abcd.pdf` written `0644` with `ArtifactFileFixtures.write`, a capturing `launch` → URL is under `copies`, not the object; same bytes; `posixPermissions` `0o400`, its folder `0o700`; the object's bytes and mode unchanged | AC-1.1 |
| T-5 | Swift | `ProjectFilesTests` `copyForOpeningRefusesALinkOrFIFO` *(new)*, arguments symlink to an outside PNG (`ArtifactFileFixtures.linkToOutsidePNG`), a FIFO (`mkfifo`) and a missing path | `copyForOpening` throws `.missing`; no `<UUID>` folder is left in `copies` | AC-1.7, D-5 |
| T-6 | Swift | `ProjectFilesTests` `copyDescriptorWritesAReadOnlyFile` *(new)* | `copyDescriptor` from `open(object, O_RDONLY)` into `open(folder, O_RDONLY | O_DIRECTORY)` → a file with the same bytes, mode `0o400`; a name already there → throws `.notOpened` | D-4, D-5 |
| T-7 | Swift | `AppLaunchTests` `launchAndQuitRemoveOpenedCopies` *(new)* | Delegate with `openedCopies` a unique folder holding a file → after `applicationWillFinishLaunching` gone; recreated → after `applicationWillTerminate` gone; a delegate whose folder does not exist → both hooks return without error | AC-1.6, D-8 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/ingest`, `core/derivatives`, `api/ffi/handlers` tests that touch objects, when run as a non-root user.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: source-layer-data-model.md § Content-addressed storage
- [ ] PR description: what shipped, AC evidence, deviations, manual check, and D-9's one-off command with its check
```

## 10. Manual check

1. Run D-9's command on the dogfood project; its check prints `0`.
2. AC-1.1: open an image Artifact with Open. Preview's title bar names a file; in Terminal, `ls -l "$TMPDIR"provenencia-opened/*/` shows it `-r--------`.
3. AC-1.2: rotate the image in Preview (unlock if asked) and close the window. `shasum -a 256` of the stored object equals its name (bar 9).
4. AC-1.4: attach the same image to another Artifact on the Source: it saves with no error, and the object is still `-r--------`.
5. AC-1.3: import a new file; its object is `-r--------`.
6. AC-1.6: quit the app: `ls "$TMPDIR"provenencia-opened` reports no such folder. Open a file, force-quit the app, launch it: the folder is gone again.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Go test writes into a store-installed object and fails only off root | STEP-2's grep; Must-stay-green note |
| Preview treats each Open as a new document, so a second Open shows a second window | Accepted by D-3 |

**Stop and report if:**

- `installTemp` no longer serves both `Temp.Install` and `WriteIfAbsent`, or a non-test path in `core` or `api` opens an object for write.
- `root.Chmod` on the temp fails on APFS in a test or the manual check (D-2 hides it; the object would stay writable).
- `fcopyfile` or the `O_NOFOLLOW` open cannot be called from Swift as D-4 says.
- A test or caller needs `openObject` to hand over the object itself.
- Preview, in the manual check, writes through the copy to the object.

## 12. Open questions

None.

## 13. PR

**Title:** S18-16 — Stored originals are read-only, and Open uses a copy
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; D-9's one-off command and its check; `Plan: docs/deployment-plan/spike-18/prs/S18-16-read-only-originals.md`.
