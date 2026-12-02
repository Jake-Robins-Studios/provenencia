# S18-39 — One scripting hook for the fake

**Status:** Landed in #1103 (2026-12-02)
**Landed:** `FakeCall` has an explicit `init(method:payload:)`, because its `payload` is private; `FakeScript` shares a private `holdLocked(_:)` between `hold(_:)` and `enter` (MNT-2). Built on `bb8f36b61`, with the §4 rows still true.
**Spike / slice:** Spike 18 · Batch 11 — Boards and the test fake
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR changes the DEBUG-only test fake and its guidance; no view is touched)
**Board:** —
**Depends on:** —
**Blocks:** S18-13
**Branch:** `s18-39-fake-script-hook`
**Version bump:** none — `FakeStore` is compiled only under `#if DEBUG` and the shipped app does not change ([`docs/versioning.md`](../../../versioning.md); `add-swift-test` "Do not bump `VERSION` for tests-only")
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [audit M32](../app-audit.md#m32--each-new-rpc-adds-hand-kept-scripting-to-the-fake-in-one-of-three-conventions); working rule "(Batch 11) The fake holds data, not rules"; the map's scope entry for S18-39; bar 20's last clause
**Planned:** 2026-12-02 against `main` @ `32225fb`
**Review:** [`S18-39-fake-script-hook.review.md`](S18-39-fake-script-hook.review.md) — Fits with changes, Ready with changes; 1 round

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

Each new RPC today adds its own scripting to `FakeStore` in one of three shapes: a `…Error` var, a typed `…Calls` array or counter (or a string in `recordedCalls`), and a named `FakeHold`. This PR adds one hook, `FakeStore.script`, keyed by `CoreMethod`, that scripts an error, holds a call, and records it, for any fake method that enters it. `projectInfo` is the first method wired, so S18-13 scripts its open failure with one line and adds no `projectInfoError` var.

**Why now.** S18-13 needs a scripted `projectInfo` error; the working rule says new fake scripting uses the hook, so the hook lands first.

**What stays.** Every existing scripting var and hold keeps working (first Out row). No test changes behavior.

## 2. User stories

**US-1.** As a contributor writing a test for a new RPC, I script its failure, pause it, and read its calls through one hook keyed by its `CoreMethod`, so the fake gains no new per-method var.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `fake.script.fail(CoreMethod.getProjectInfo, with: E)`; call `projectInfo(projectDir: "/p")` | It throws `E` |
| AC-1.2 | Then `fake.script.fail(CoreMethod.getProjectInfo, with: nil)`; call again | It answers the seeded `projectInfos["/p"]` |
| AC-1.3 | `fake.script.hold(CoreMethod.getProjectInfo).isOn = true`; start a call; `await hold.untilSuspended(1)` | The call is suspended and already recorded: `fake.script.calls(CoreMethod.getProjectInfo).count == 1`; after `release()` it answers |
| AC-1.6 | Two calls, `fake.script.resetCalls()`, one call to `"/c"` | `fake.script.allCalls` holds exactly the `"/c"` call |
| AC-1.4 | Two calls, `projectDir` `"/a"` then `"/b"` | `fake.script.calls(CoreMethod.getProjectInfo).map { $0.arguments(as: String.self) } == ["/a", "/b"]`, and `fake.script.allCalls` holds both in that order |
| AC-1.5 | A hold and an error both scripted; call, then release | The call is recorded, suspends, and on release throws the error (order: record, hold, throw) |

**US-2.** As a contributor reading the test guidance, I find the hook named as the way to script a new fake method.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Read `add-swift-test` and `.cursor/rules/swift-tests.mdc` | Both carry STEP-3's text: the hook for a newly scripted method, and how an existing method moves to it |

## 3. Scope

| In | Covered by |
| --- | --- |
| `FakeScript` and `FakeCall` *(new)*: error, hold and recorded-call hook keyed by `CoreMethod`, with `resetCalls()` | STEP-1, AC-1.1–1.6 |
| `FakeStore.script` property, and `FakeStore.projectInfo` wired through it | STEP-1, AC-1.1–1.6 |
| Tests of the hook through `FakeStore.projectInfo` | STEP-2 |
| `add-swift-test` and `swift-tests.mdc` name the hook | STEP-3, AC-2.1 |

| Out | Home |
| --- | --- |
| Moving the existing `…Error` vars, `…Calls` arrays, counters, `recordedCalls` strings, delays and named holds to the hook | Each moves when a later PR next touches that method (working rule, Batch 11), by STEP-3's guidance |
| Moving `FakeHold` out of `FakeStore.swift` | not planned |
| `OnboardingModelTests`'s `ThrowingStore` (a whole-protocol throwing stub) | S18-13, which owns the `projectInfo` failure tests, or when next touched |
| Scripting `projectInfo`'s failure in `OnboardingModelTests` and `load`'s handling of it | S18-13 |
| `projectInfo` calling `markCatalogSessionHeld` (it does not today) | not planned: `projectInfo` keeps its body |
| Splitting `GenealogyStore`, `GoStore` and `FakeStore` by area | not planned (dropped in the map) |
| The fake's seeded-read stubs and coded not-found errors | S18-38 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Method keys | `macos/App/Platform/CoreInvoke.swift` `CoreMethod` | Caseless enum of `static let x = Int32(Provenencia_Engine_V1_Method.x.rawValue)`; `GoStore` passes one per store method (`GoStore.projectInfo` passes `CoreMethod.getProjectInfo`) |
| Hold | `macos/App/Platform/FakeStore.swift` `FakeHold` (top of file) | Lock-guarded pause: `isOn`, `wait()`, `release()`, `releaseNewest()`, `untilSuspended(_:)`, `count`. Reused as is |
| Error vars | `FakeStore.swift` `listSourcesError`, `updateSourceError`, … (51 vars) | One `Error?` var per method, checked inside the method's `withState` |
| Call records | `FakeStore.swift` `getSourceMoveImpactCalls`, `copySourceCalls`, `getSourceWorkspaceCalls`, `recordedCalls`, `previewCalls` + `resetPreviewCalls()` | Typed arrays, `Int` counters, and `recordedCalls: [String]` for order across methods. About 25 tests clear `recordedCalls = []` and then expect an exact list; several assert absence across all methods (`CitationComposerDepictionTests` `recordedCalls.isEmpty`, `!…contains { $0.hasPrefix("updateCitation") }`) |
| Holds and delays | `FakeStore.swift` `updateSourceHold`, `getSourceMoveImpactHold`, … (20 `let …Hold = FakeHold()`); `createCitationDelayNanoseconds`, `personRecordLinksDelayNanoseconds` | One named hold per method, awaited where the method chooses: `getDraftMetadataBoard` and `updateSourceType` wait before they record, the reverse of D-2. Two timed delays are a fourth shape |
| First user | `FakeStore.swift` `projectInfo(projectDir:)` | Answers `projectInfos[projectDir]` or a folder-derived `ProjectInfo` inside `withState`; cannot fail, record or hold |
| State lock | `FakeStore.swift` `withState`, `stateLock` | Recursive lock around each method's synchronous body; never held across an `await` |
| Guidance | `.agents/skills/add-swift-test/SKILL.md` "FakeStore" and "pause a fake call" bullets; `.cursor/rules/swift-tests.mdc` last bullet | Name "`…Error` hooks" and per-method `FakeHold`s as the shape to follow |
| Tests | `macos/ProvenenciaTests/FakeStoreBooleanTests.swift` | The one suite that tests the fake itself; no test of `projectInfo` on the fake |

**Precedent.** `FakeHold` (`8c378f0`) replaced hand-rolled continuations with one lock-guarded type: copy its lock discipline (an `NSLock` in synchronous members only) and its doc comments. `resetPreviewCalls()` is the precedent for `resetCalls()`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The hook is one `FakeScript` object, `FakeStore.script`, keyed by the `Int32` of `CoreMethod`; a fake method uses the constant `GoStore`'s same method passes. Precondition messages name the method through `Provenencia_Engine_V1_Method(rawValue:)`, inside `FakeScript` only | The working rule names `CoreMethod`; tests use no generated protobuf type (`add-swift-test`) | Key by `Provenencia_Engine_V1_Method` — tests would name the generated enum |
| D-2 | A wired fake method calls `try await script.enter(method, arguments)` first, before `withState`. `enter` records the call under the lock, releases it, awaits the method's hold, then reads the scripted error under the lock and throws it; an error set or cleared during the hold decides | A held call is already recorded; a failed call still records | Throw before record — a failed call would vanish from the log |
| D-3 | A scripted error persists until `fail(method, with: nil)` | Same as every `…Error` var today, so moving one changes no test | One-shot errors — a different semantics to learn per method |
| D-4 | Calls are one ordered list, `allCalls`, of `FakeCall`; `calls(_:)` filters it and `resetCalls()` empties it. A `FakeCall` keeps its arguments as a private `any Sendable` `payload`, read with `arguments(as:)`, which stops the test (`preconditionFailure`) on a type mismatch | Per-method lists and order from one store; a wrong cast fails loudly, as `sourceMoveImpacts`' missing seed does | Typed arrays per method, or strings as `recordedCalls` — the shapes being replaced |
| D-5 | `FakeScript` takes the set of wired methods at `init`. `fail`, `hold`, `calls(_:)` and `enter` stop the test (`preconditionFailure`) on a method outside it. Its doc comment says it does not catch a listed method that never calls `enter` | A hold on a method that never enters makes `untilSuspended` wait forever (no deadline, by design) | No guard — a mis-keyed hold hangs the suite instead of naming the method |
| D-6 | `hold(_:)` returns one `FakeHold` per method, made on first use under the lock and the same instance after | Reuses `FakeHold` unchanged; tests keep `isOn`, `release()`, `untilSuspended(_:)` | A new pause type |
| D-7 | `FakeScript` and `FakeCall` live in `macos/App/Platform/FakeScript.swift` *(new)* under `#if DEBUG`; `FakeHold` stays where it is | `FakeStore.swift` is 3,950 lines; a new type gets its own file. `Platform` is a synchronized folder: no `project.pbxproj` edit | Inside `FakeStore.swift` — grows the file the audit names |
| D-8 | Only `projectInfo` is wired here; its arguments are `projectDir` (a `String`) | S18-13 is the first test user; first Out row | Wire every method now — duplicates each existing var and hold |
| D-9 | The names stay `FakeScript` and `script`, the map's "scripting hook"; the doc comment says it scripts failures, holds and the call log, not answers, which stay seeded properties | The map and the audit name it so | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Platform/FakeScript.swift` *(new)* | file | `macos/App/Platform/FakeStore.swift` | D-7 |
| `FakeScript` *(new)* | type | `FakeHold`; the per-method vars on `FakeStore` | `FakeHold` is one pause; the hook owns one per method plus errors and calls. Searched `CoreMethod` uses under `macos/App/Platform` and `macos/ProvenenciaTests`: only `GoStore` keys by it |
| `FakeCall` *(new)* | type | `CopySourceCall`, `RenderCitationPreviewCall` | Those are one method's argument structs; `FakeCall` carries any method's arguments (D-4). A test may still pass such a struct as `arguments` |
| `FakeStore.script` *(new)* | property | `FakeStore.recordedCalls` | Strings, writes only, no error or hold |
| `macos/ProvenenciaTests/FakeScriptTests.swift` *(new)* | test file | `FakeStoreBooleanTests.swift` | That suite tests one Observation rule; a separate suite per fake concern |

Signatures (sketch; doc comments as `FakeHold` has):

```swift
#if DEBUG
struct FakeCall: Sendable {
    let method: Int32
    private let payload: any Sendable
    func arguments<T>(as _: T.Type) -> T          // preconditionFailure on mismatch (D-4)
}

final class FakeScript: @unchecked Sendable {
    init(wired: Set<Int32>)
    func fail(_ method: Int32, with error: (any Error)?)
    func hold(_ method: Int32) -> FakeHold
    var allCalls: [FakeCall] { get }              // every call, in order
    func calls(_ method: Int32) -> [FakeCall]
    func resetCalls()
    func enter(_ method: Int32, _ arguments: any Sendable) async throws
}
#endif
```

On `FakeStore`: `let script = FakeScript(wired: [CoreMethod.getProjectInfo])`, beside `recordedCalls`, with a doc comment that says a method joins by calling `enter` first and adding its `CoreMethod` to `wired`.

**Builds on.** `FakeHold` (unchanged), `CoreMethod`, the `#if DEBUG` fake.
**Deletes.** None — nothing becomes dead (first Out row).
**Next adds.** S18-13 scripts `fail(CoreMethod.getProjectInfo, …)`. A later PR that touches a scripted method moves it by STEP-3's guidance.

### Reach

None — no app code path changes; only `FakeStore.projectInfo` gains an entry, and with nothing scripted it answers as today.

### Scale

None — test-only; a test makes a handful of calls.

### Edges

- **Assumptions.** `FakeStore` calls the hook outside `withState`; `FakeScript`'s lock is never held across the hold's `await` (D-2; T-3 reads the log while a call is held).
- **Neighbors.** Nothing scripted → `projectInfo` answers the seed or the folder-derived info as today (T-1). Error cleared → answers again (T-1).
- **Removed inputs.** None — no rule decides over data.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — test data only.

### Schema

None — no catalog change.

### Go core

None — Swift test fake only.

### FFI

None — no RPC change.

### macOS

None — no view. Code changes are in `FakeScript.swift` *(new)* and `FakeStore.swift` (property and `projectInfo`), both under `#if DEBUG`.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The hook, and `projectInfo` through it**
Files: `macos/App/Platform/FakeScript.swift` *(new)*, `macos/App/Platform/FakeStore.swift`. Skill: `add-swift-test`.
Do: add `FakeCall` and `FakeScript` per the sketch and D-2–D-6, the whole file inside `#if DEBUG`. Add `FakeStore.script`. In `FakeStore.projectInfo`, call `try await script.enter(CoreMethod.getProjectInfo, projectDir)` before the existing `withState` body, and leave that body as it is.
Check: `xcodebuild build -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` succeeds with no new warning.

**STEP-2 — Tests**
Files: `macos/ProvenenciaTests/FakeScriptTests.swift` *(new)*. Skill: `add-swift-test`.
Do: T-1 to T-4 in §8, calling `FakeStore.projectInfo`. Shape as `FakeStoreBooleanTests`: a non-actor `@Suite struct`; `E` is `private enum ScriptBoom: Error { case boom }` in the file; a held call runs in `Task { try await store.projectInfo(projectDir: "/p") }`, read with `try await task.value`; wait for it with `untilSuspended(1)`, never `waitUntil`.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/FakeScriptTests CODE_SIGNING_ALLOWED=NO` passes.

**STEP-3 — Guidance**
Files: `.agents/skills/add-swift-test/SKILL.md`, `.cursor/rules/swift-tests.mdc`.
Do: in the skill's "FakeStore" bullet, replace "`…Error` hooks" with "the hook `FakeStore.script`" and add the bullet below after it. In the rule's last bullet, replace "matching `…Error` hooks" with "errors, holds and calls through `FakeStore.script`" and append the bullet's first two sentences. In the skill's "pause a fake call" bullet, add "A method on the hook uses `script.hold(CoreMethod.x)`."

> A newly scripted fake method calls `try await script.enter(CoreMethod.x, arguments)` first and joins `wired`; tests use `script.fail`, `script.hold`, `script.calls` and `script.resetCalls()`, and the method gets no `…Error` var, `…Calls` array, counter, delay or named hold. An existing method moves to the hook when a PR next touches it, and its old var, calls and hold go. A method that appended to `recordedCalls` moves with every test that reads its string (`rg '"<method>' macos/ProvenenciaTests`), and an absence check across all methods reads both logs until the last such method has moved. A hold that waited before recording now records first: recheck counts read while the call is held. A timed delay becomes `script.hold`.

Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-4 — Docs**
Files: `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-39-fake-script-hook.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Script the test fake's errors, holds and calls through one hook keyed by method.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `macos/ProvenenciaTests/FakeScriptTests.swift` `scriptedErrorThrowsUntilCleared` *(new)* | Seed `projectInfos["/p"]`; `fail(getProjectInfo, with: E)` → `projectInfo("/p")` throws `E`; `fail(…, with: nil)` → answers the seed | AC-1.1, AC-1.2, D-3 |
| T-2 | Swift | `FakeScriptTests` `callsAreRecordedInOrderWithArguments` *(new)* | `projectInfo("/a")`, `projectInfo("/b")` → `calls(getProjectInfo)` arguments `["/a", "/b"]`; `allCalls.map(\.method)` is two `getProjectInfo`; `resetCalls()`, `projectInfo("/c")` → `allCalls` is the one `"/c"` call | AC-1.4, AC-1.6, D-4 |
| T-3 | Swift | `FakeScriptTests` `heldCallIsRecordedBeforeItAnswers` *(new)* | `hold(getProjectInfo).isOn = true`; start a call in a `Task`; `untilSuspended(1)` → `calls(getProjectInfo).count == 1`; `release()` → the task returns the info | AC-1.3, D-2, D-6 |
| T-4 | Swift | `FakeScriptTests` `heldFailingCallThrowsOnRelease` *(new)* | Hold on and `fail(…, with: E)`; start a call; `untilSuspended(1)`; `release()` → the task throws `E`; `calls(getProjectInfo).count == 1` | AC-1.5, D-2 |

D-5's guard stops the process, so it has no automated test; T-1–T-4 pass only through wired calls.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `OnboardingModelTests` (calls `FakeStore.projectInfo` through `OnboardingModel.load`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none added
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: none, as the header says
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ — no brief
- [ ] Domain doc: none changes; add-swift-test and swift-tests.mdc updated (STEP-3)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

None in the app — nothing drawn or run in the shipped app changes. The reviewer reads `FakeScriptTests` and confirms that `add-swift-test` and `swift-tests.mdc` name the hook (AC-2.1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Swift 5 mode with complete strict concurrency rejects `any Sendable` arguments or the stored `(any Error)?` | `FakeScript` is `@unchecked Sendable` with its own lock, as `FakeHold` and `FakeStore` are |
| A test scripts a method that never enters the hook and hangs on its hold | D-5's guard stops the test with the method named |

**Stop and report if:**

- `FakeStore.projectInfo` or `FakeHold` no longer matches §4 at your base.
- STEP-1's build reports a concurrency warning or error that `@unchecked Sendable` and the lock do not clear.
- An existing test fails after STEP-1 (the hook must change nothing when nothing is scripted).
- `scripts/check-guidance-names.py` flags a name that this plan's sketch uses.

## 12. Open questions

None.

## 13. PR

**Title:** S18-39 — One scripting hook for the fake
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence (T-1–T-4); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-39-fake-script-hook.md`.
