# Ship log — S18-16 Stored originals are read-only, and Open uses a copy

**Plan:** [`S18-16-read-only-originals.md`](S18-16-read-only-originals.md) · **Branch:** `s18-16-read-only-originals` · **PR:** #1117
**State:** ready

## Round 0 — implement
Head `67108bb23`. Gate PASS (orchestrator run). Report: version bump 0.65.2 → 0.65.3 (main had moved past the plan's 0.65.0); plan Status wording `Landed in #1117 (2026-12-02)` to satisfy check-plan-docs; plan line numbers drifted. The report claimed every T-# was done; T-7 was not (CON-1).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. (route-reviewers: all four RUN.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-2, SEC-1 | CON, SEC | major | `launchTurnsOffWindowTabs` deletes the real `$TMPDIR/provenencia-opened` | Fix now → F-1 | verified: `AppLaunchTests.swift:23-31` calls the hook on a default delegate; `ProvenenciaApp.swift:16,30` removes `openedCopies` |
| CON-1, MNT-3 | CON, MNT | major | T-7 `launchAndQuitRemoveOpenedCopies` missing; `.tempFolders` trait unused | Fix now → F-1 | verified: no hit for the name under `macos/ProvenenciaTests`; STEP-4 requires it |
| UX-1 | UX | major | A save from Preview/Word lands in the temp copy folder and is lost at quit | To user → answered: lock the folder → F-2 | user, 2026-12-03: lock `<UUID>/` 0500; supersedes D-3's 0700 for the inner folder |
| UX-2 | UX | minor | `.notOpened` message blames the other app when the copy fails | Fix now (comment only) → F-5 | user, 2026-12-03: keep the message per D-5, update the translator comment |
| UX-3 | UX | minor | No in-progress state on Open; a slow cross-volume copy can be pressed twice | Follow-up | needs new state in two views this PR does not touch (`SourceArtifactsSection`, `EvidenceGraphModel`) |
| CON-3 | CON | minor | T-5 never reaches the cleanup arm after the folder is made | Fix now → F-3 | verified: every T-5 case throws before `createDirectory`; merged with MNT-5 so one arm is reachable |
| SEC-2 | SEC | minor | `O_NOFOLLOW` covers only the last component; doc comment says more | Fix now (comment) → F-5; descriptor walk Rejected | the Swift path walk is dropped on the map (plan Out line) |
| SEC-3 | SEC | minor | A clone carries `com.apple.FinderInfo`, so a swapped-in alias reaches Launch Services as an alias | Fix now → F-4 | small, agreed (`objectRefusal` already refuses aliases), reversible |
| MNT-1 | MNT | minor | `requireObjectMode` closure written twice in `file_test.go` | Fix now → F-6 | verified: identical closures at `file_test.go:110-119`, `:253-262` |
| MNT-2 | MNT | minor | Guidance says Open hands a copy, then "opens the object" | Fix now → F-5 | verified: `macos-client.mdc:21`, `application-stack.md:204` |

Nits (logged): `MNT-4 · ProjectFiles.swift:147 · copyForOpening sits after launch(_:), not next to objectRefusal` · `MNT-5 · ProjectFiles.swift:159-182 · two do/catch blocks both remove folder; one would do (taken into F-3)` · `CON-4 · ship log State/PR stale (fixed here)`

### Fix plan 1

**F-1 — Launch tests never touch the real copies folder; add T-7** (from CON-1, CON-2, SEC-1, MNT-3)
Files: `macos/ProvenenciaTests/AppLaunchTests.swift`. Skill: `add-swift-test`.
Do: in `launchTurnsOffWindowTabs` (make it `throws`), build the delegate, set `delegate.openedCopies = try TempFolders.makeFolder()`, then call `applicationWillFinishLaunching`. Add T-7 `launchAndQuitRemoveOpenedCopies` exactly as plan §8 T-7 says: a unique folder holding a file is gone after `applicationWillFinishLaunching`; recreated, gone after `applicationWillTerminate`; a delegate whose folder does not exist returns from both hooks without error. After F-2, T-7's folder holds a locked `<UUID>/` (0500) with a 0400 file, so the test proves removal of a locked copy.
Check: `grep -n "openedCopies" macos/ProvenenciaTests/AppLaunchTests.swift` shows every `ProvenenciaAppDelegate()` that calls `applicationWillFinishLaunching` sets it first; scripts/check-pr.sh PASS.

**F-2 — Lock each copy's folder after the copy** (from UX-1; user's call)
Files: `macos/App/Platform/ProjectFiles.swift`, `macos/App/App/ProvenenciaApp.swift`, `macos/ProvenenciaTests/ProjectFilesTests.swift`, `macos/ProvenenciaTests/AppLaunchTests.swift`.
Failing test first: extend the existing T-4 `copyForOpening` happy-path test — the returned copy's parent folder has mode `0o500`.
Do: in `copyForOpening`, after the `fchmodat` of the file, `fchmod(dirfd, 0o500)` (a failure is `.notOpened`, cleanup as today). Every removal of a copies folder must first make its `<UUID>` children writable: write one internal `ProjectFiles.removeOpenedCopies(at:)` that walks the top level of the folder, `chmod`s each child directory `0o700`, then `removeItem(at:)` the folder, ignoring errors; `ProvenenciaAppDelegate.removeOpenedCopies()` calls it, and `copyForOpening`'s failure cleanup does the same for its one folder (make it writable, then remove). Do not edit the D-3 row; record in the plan's Landed note: "Each `<UUID>` folder is locked 0500 after the copy (user, review UX-1), superseding D-3's 0700 for the inner folder."
Check: T-4 asserts 0500; T-7 removes a locked folder; scripts/check-pr.sh PASS.

**F-3 — One cleanup arm in `copyForOpening`, and a test that reaches it** (from CON-3, MNT-5)
Files: `macos/App/Platform/ProjectFiles.swift`, `macos/ProvenenciaTests/ProjectFilesTests.swift`.
Failing test first: a new T-5 argument or case — `copies` is an existing folder with mode `0o500` → `copyForOpening` throws `.notOpened` and `copies` has no entries afterwards (restore `0o700` in a `defer` so `.tempFolders` can clean up).
Do: merge the two `do`/`catch` blocks into one `do` that creates the folders, clones or copies, and chmods; its single `catch` removes the `<UUID>` folder (writable first, per F-2) and rethrows an `ObjectRefusal`, mapping any other error to `.notOpened`.
Check: the new case passes; scripts/check-pr.sh PASS.

**F-4 — A copy never carries Finder alias info** (from SEC-3)
Files: `macos/App/Platform/ProjectFiles.swift`, `macos/ProvenenciaTests/ProjectFilesTests.swift`.
Failing test first: `copyForOpeningDropsFinderInfo` — a regular file with a `com.apple.FinderInfo` xattr whose alias flag is set (32 bytes, byte 8 = `0x80`, via `setxattr`) → the copy has no `com.apple.FinderInfo` (`getxattr` returns -1 with `ENOATTR`).
Do: after the clone or fallback copy and before the chmods, `removexattr` of `com.apple.FinderInfo` on `{folder}/{name}` with `XATTR_NOFOLLOW`; `ENOATTR` is fine, any other failure is `.notOpened`. Fix the D-4 sentence in the type's doc comment: a clone's Finder info is dropped, since it can mark an alias.
Check: the test passes; scripts/check-pr.sh PASS.

**F-5 — Comments and guidance say what the code does** (from SEC-2, MNT-2, UX-2)
Files: `macos/App/Platform/ProjectFiles.swift`, `.cursor/rules/macos-client.mdc:21`, `docs/application-stack.md:204`, `macos/App/Resources/Localizable.xcstrings` (`objectOpen.notOpened.message` comment only).
Do: `copyForOpening`'s doc comment: `O_NOFOLLOW` refuses a symlink at the object itself; the shard folders are checked by `objectRefusal`'s walk only. In both guidance lines, "opens the object with the app for its file type" → "opens the copy with the app for the object's file type". Translator comment → "Error when Open cannot copy a stored file or macOS fails to open the copy in its app; argument is the file name". No string value changes.
Check: `grep -rn "opens the object with the app" .cursor docs` prints nothing; scripts/check-pr.sh PASS.

**F-6 — One mode helper in `file_test.go`** (from MNT-1)
Files: `core/ingest/file_test.go`.
Do: replace both `requireObjectMode` closures with one package-level `requireMode(t *testing.T, path string, mode os.FileMode)` shaped like `core/objectstore/objectstore_test.go`'s; both subtests call it.
Check: `grep -n "requireObjectMode" core` prints nothing; `go test ./core/ingest/...` passes.

## Round 1 — fix
Head `0c26d4658`. Gate PASS (orchestrator run). F-1 to F-6 done. The implementer wrote the F-2, F-3 and F-4 tests together with their fixes and did not run them red first. MNT-1, MNT-2, MNT-3 read by the orchestrator: **Resolved** (`requireMode` at `core/ingest/file_test.go:506`; both guidance lines say "opens the copy"; `AppLaunchTests` uses `TempFolders` at lines 28-60).

## Round 2 — review
Reviewers: CON, UX, SEC+PRF (each had a Fix-now major). MNT not re-sent (minors only; read above). CON-1, CON-2, SEC-1, UX-1 **Resolved**. UX: clean. SEC+PRF: clean, no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-5 | CON | minor | Two Open tests whose `launch` throws leave a locked copy folder in `$TMPDIR` every run | Fix now → F-7 | verified: `TempFolders.withRoot` removes the root with `try? removeItem`, which fails on a 0500 child; `openObjectReportsNotOpenedWhenLaunchThrows` and `openObjectPassesARefusalThrough` add no `defer` |

### Fix plan 2

**F-7 — The `.tempFolders` trait removes a root that holds a locked folder** (from CON-5)
Files: `macos/ProvenenciaTests/TempFolders.swift`, `macos/ProvenenciaTests/ProjectFilesTests.swift`. Skill: `add-swift-test`.
Failing test first: in the suite that tests `TempFolders` (or a new `TempFoldersTests` case), `withRoot` whose body makes a folder under `current`, a 0500 subfolder holding a 0400 file → after `withRoot` returns, the root does not exist.
Do: in `withRoot`'s cleanup, before `removeItem(at: root)`, walk every directory under the root (`fileManager.enumerator(at:)`, directories only, without following links) and set it `0o700`, then remove the root. Then delete the two `defer { ProjectFiles.removeOpenedCopies(at: copies) }` lines in `ProjectFilesTests` (lines 280 and 353): the trait now covers them, and the two tests CON-5 names need nothing added. Update the type's doc comment: locked folders are made writable first.
Check: `grep -n "removeOpenedCopies" macos/ProvenenciaTests/ProjectFilesTests.swift` prints nothing; after the gate, `ls -d "$TMPDIR"provenencia-tests-* 2>/dev/null` lists nothing new; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `b14b8d81c`. Gate PASS (orchestrator run). F-7 done; its test ran red first (root left behind), green after. Not reviewed again (Fix plan 2 is gated only).

## Result
Gate PASS · open: none · follow-ups: UX-3 (user, 2026-12-03: ships on this PR as USR-1) · to user: UX-1 (answered: lock), UX-2 (answered: comment only)

## User round 1 — implementer + review
Batch: USR-1 (user, 2026-12-03). Path chosen by the user: implementer + review. Look chosen by the user: disable + spinner.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Open needs a working state; it is a main requirement of this feature, so it ships on this PR (was UX-3) | Fix → U-1 |

### Fix plan U1

**U-1 — Open shows it is working and ignores a second press** (from USR-1, UX-3)
Files: `macos/App/Features/Sources/SourceArtifactsSection.swift`, `macos/App/Features/Sources/SourcePageArtifactRow.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift`, `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/SourcePageModelTests.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Skills: `add-swift-test`, `add-localized-string`, `add-ui-component` (compose the kit; no new component).
Failing tests first: `SourcePageModelTests` `openIgnoresASecondPressWhileOpening` and `EvidenceGraphModelTests` `openSelectedFileIgnoresASecondPressWhileOpening` — with an opener that suspends until the test resumes it, the first Open sets the model's opening state; a second Open while it is set calls the opener zero more times; after resume the state clears (also when the opener returns a refusal).
Do:
- Each model gets one injectable opener property, `var openObject: @MainActor (String, String) async -> ProjectFiles.ObjectRefusal? = { await ProjectFiles.openObject(projectDir: $0, relPath: $1) }` ("Replaced by tests."), and calls it instead of `ProjectFiles.openObject` directly.
- `SourceArtifactsSection`: `private(set) var openingArtifactID: String?`. `open(_:)` returns at once when it is non-nil; sets it to `art.id` before the await and clears it in a `defer`.
- `EvidenceGraphModel`: `private(set) var isOpeningFile = false`, same guard, set and `defer` clear in `openSelectedFile()`.
- Evidence Graph: `openFileButton` passes `loading: model.isOpeningFile` to `PVButton` (the kit's spinner-and-disabled state; no other change).
- Source page row: while `model.artifacts.openingArtifactID == art.id`, the thumbnail button is `.disabled` and shows a small `ProgressView().controlSize(.small)` overlaid at its center (as `PVButton`'s loading spinner), and carries `.accessibilityValue(Text(L10n.ObjectOpen.opening))`. Other rows' thumbnails are disabled too while any Open runs (the model ignores them anyway); only the opening one shows the spinner.
- One new string `L10n.ObjectOpen.opening` = "Opening…", comment "Accessibility value on a file's Open control while Provenencia makes the copy it hands to the file's app". Through `add-localized-string`.
Check: both new tests pass; `grep -rn "ProjectFiles.openObject(" macos/App/Features` prints only the two default opener closures; scripts/check-pr.sh PASS.

Implemented at `c0bc60cb8`; both new tests ran red first (did not compile). Gate PASS. Merged `origin/main` (11 commits, clean); gate PASS on the merge.

Review (quick lens): clean.

| ID | Lens | Severity | Title | Decision |
| --- | --- | --- | --- | --- |
| QCK-1 | UX | minor | Evidence Graph Open gives VoiceOver no "Opening…" value; the Source page thumbnail does | To user → quick fix (user, 2026-12-03): `.accessibilityValue` on `openFileButton`, `2ac4f4c5b`. No test: no unit test reaches a view modifier. Gate PASS |

## User round 2 — quick fix
Batch: USR-2 (user, 2026-12-03). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | After the one-off `chmod 0400` on the dogfood project, no file opens | Fixed in `86ff63cb5`. Cause: F-4's `removexattr` ran on the copy while it still had the object's 0400 (a clone keeps the mode; the fallback creates 0400), and macOS refuses it with `EACCES` on a file its owner cannot write, so every Open was `.notOpened`. Every Open test used a 0644 source, so none reached it. Fix: `fchmodat` 0600 before `removexattr`. `openObjectLaunchesAReadOnlyCopy` and `copyForOpeningDropsFinderInfo` now start from a 0400 object; both ran red (`.notOpened`) first |

Gate PASS at `86ff63cb5`.

## Cost
Plan: 3,916 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 125k |
| 1 | CON | opus | 62k |
| 1 | MNT | opus | 63k |
| 1 | UX | opus | 49k |
| 1 | SEC+PRF | opus | 60k |
| 1 fix | implementer | sonnet | 90k |
| 2 | CON | opus | 46k |
| 2 | UX | opus | 33k |
| 2 | SEC+PRF | opus | 44k |
| 2 fix | implementer | sonnet | 68k |
| U1 | implementer | sonnet | 84k |
| U1 | quick lens | opus | 30k |
| U1 | orchestrator (quick fix QCK-1) | — | — |
| U2 | orchestrator (quick fix USR-2) | — | — |
| | **Total** | | **754k** |
