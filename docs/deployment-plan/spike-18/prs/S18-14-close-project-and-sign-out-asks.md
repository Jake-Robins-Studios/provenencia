# S18-14 — Close project, and Sign out asks first

**Status:** Landed in #1129 (2026-12-03)
**Landed:** `LeaveCommandsTests.eachCommandAsksFirst` takes a `Sendable` enum case in place of a key path (`KeyPath` is not `Sendable`, which the gate's warning check refuses); T-6 adds a dirty `Draft` to the window's list in place of a page entry under `OnboardingView`; the version is 0.68.0. Built on `bc9677ae9`, with the §4 rows still true.
**Spike / slice:** Spike 18 · Batch 4 — Opening and closing a project
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S18-D4](../design/archive/S18-D4-sign-out-and-close-project.md), board agreed 2026-12-03
**Board:** agreed 2026-12-03 (user). [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), page *Workspace Chrome*, Part 5 *S18-D4*: frames `so-1a` (Regular), `so-1b` (Wide), `so-2` (over choose-file), `so-3` (File menu), `so-4` (after "Discard changes?"). § 6 macOS describes each frame in words, so the implementer can build from this file if the link is not opened
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)), S18-03 (landed [#1083](https://github.com/Jake-Robins-Studios/provenencia/pull/1083)), S18-13 (landed [#1123](https://github.com/Jake-Robins-Studios/provenencia/pull/1123)), S18-D4
**Blocks:** —
**Branch:** `s18-14-close-project-and-sign-out-asks`
**Version bump:** minor — a new command, Close Project ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** audit H9 ([`../app-audit.md`](../app-audit.md)); working rules "(Batch 4) Close project keeps the identity; Sign out asks", "(Batch 1) Every way of leaving asks one check, which holds one step", "(Batch 1) A leave that is not a navigation is refused while another leave is held and a sheet is up"; [`unsaved-work.md` § 2](../unsaved-work.md); the Landed notes of S18-03 and S18-13
**Planned:** 2026-12-03 against `main` @ `e73b9c1`
**Review:** [`S18-14-close-project-and-sign-out-asks.review.md`](S18-14-close-project-and-sign-out-asks.review.md) — Fits with changes — Ready; two rounds; no blocker open; AC-2.5 answered by the user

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

A researcher can leave a project without signing out: File ▸ Close Project returns to choose-file with the project they closed selected and their identity kept. Sign out, from the app menu or from choose-file's footer, now asks: after the window's "Discard changes?" when there is unsaved work, a confirm says this Mac forgets who they are and their projects stay.

**Why now.** Audit H9: Sign out is the only way out of an open project, and it forgets the researcher at once. S18-13 made a failed open stay on choose-file; this PR gives the open project the same exit, and puts a question in front of the one that forgets.

**What stays.** Sign out's effect once confirmed (`OnboardingModel.signOut()`, Go `SignOut`). The window's leave check and its "Discard changes?". Quit and the window's close. Relaunch: with no last project it opens on choose-file in Create new.

## 2. User stories

**US-1.** As a researcher, when I choose File ▸ Close Project, I return to choose-file still signed in, with that project ready to reopen.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Jane Smith in *Smith Family.provenencia*, nothing unsaved; File ▸ Close Project | Choose-file, "I have a file", *Smith Family.provenencia* selected with its card, "You're signed in as Jane Smith…", Continue on; `identity.json` still there; `active-project.json` gone |
| AC-1.2 | Promote with 1 decided row; Close Project | "Discard changes?" naming "1 Promote decision". Keep editing: still on Promote. Discard: AC-1.1 |
| AC-1.3 | After AC-1.1; Continue, then Continue as Jane Smith | The workspace on *Smith Family.provenencia* |
| AC-1.4 | `removeActiveProject` fails | The workspace stays, with the error as a toast |
| AC-1.5 | Onboarding, any phase | File ▸ Close Project is off |
| AC-1.6 | After AC-1.1; quit and relaunch | Choose-file, signed in as Jane Smith, Create new selected |

**US-2.** As a researcher, when I sign out, I am told what it does before it happens.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Workspace, nothing unsaved; Provenencia ▸ Sign out | Confirm "Sign out Jane Smith?" with § 6 Strings' message; Stay signed in closes it, page unchanged |
| AC-2.2 | That confirm; Sign out (or Return) | Choose-file, Create new, nobody signed in; `identity.json` gone |
| AC-2.3 | Promote with 1 decided row; Sign out | "Discard changes?" first. Keep editing: no Sign out confirm. Discard: the decision is dropped, then the Sign out confirm; Stay signed in leaves Promote with nothing decided |
| AC-2.4 | Choose-file signed in; the footer's Sign out, or the menu's | The same confirm over choose-file; its answers as AC-2.1, AC-2.2 |
| AC-2.5 | The confirm is up; Sign out again (menu or footer) | The confirm, a clean sheet on the window's list, closes and the step shows it again: one confirm up (user, 2026-12-03) |
| AC-2.6 | Nobody signed in | Provenencia ▸ Sign out is off; the footer shows no Sign out (as today) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The menu's two leave commands, each asking the leave check (SO-3, SO-5); the window's list and the window's question declared once, on `OnboardingView` | STEP-1, STEP-3, D-1, D-9, AC-1.2, AC-2.3 |
| Close Project in the model: forget the last project, keep the identity, select it (SO-6) | STEP-2, D-4, AC-1.1, AC-1.3, AC-1.4, AC-1.6 |
| The Sign out question in the model | STEP-2, D-3, D-6, AC-2.5, AC-2.6 |
| The confirm over every phase; the footer through the coordinator; onboarding publishes both commands (SO-1, SO-2, SO-4, SO-W1) | STEP-3, D-2, D-5, AC-2.1, AC-2.2, AC-2.4 |
| File ▸ Close Project, no shortcut (SO-5) | STEP-4, D-7, AC-1.5 |
| The fake's `removeActiveProject` on the hook | STEP-2, D-8 |
| Docs: `use-catalog-session`, `macos-client-patterns.md`, `user-identity-model.md` § 8, `unsaved-work.md` | STEP-5 |

| Out | Home |
| --- | --- |
| A project switcher in the sidebar, a recent-projects list | not planned (map scope entry) |
| A read after Close Project failing as "open in another app" while a workspace call still runs | S18-15 |
| The menu's "Sign out" label case | not planned |
| Any change to Go or FFI | not planned (D-4) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sign out command | `macos/App/Platform/SignOutCoordinator.swift` `SignOutCoordinator` (`isAvailable`, `action`, `signOut()`) | One command; nothing for Close project |
| Holder | `macos/App/App/WindowCoordinators.swift` `WindowCoordinators.signOut`, `View.environment(_ coordinators:)` | Holds the coordinator above |
| Menu | `macos/App/App/ProvenenciaApp.swift` `commands` | Sign Out in `CommandGroup(after: .appInfo)`, `.disabled(!…isAvailable)`; no Close Project |
| Publisher | `macos/App/Features/Workspace/WorkspaceView.swift` `onAppear`, `onDisappear`, `@Environment(SignOutCoordinator.self)` | Publishes Sign out only while the workspace is up, so the menu item is off on onboarding |
| Footer | `macos/App/Features/Onboarding/OnboardingChooseFileView.swift` footer `leading` | Calls `model.signOut()` directly: no leave check, no confirm |
| Model | `macos/App/Features/Onboarding/OnboardingModel.swift` `signOut()`, `resetProjectChoice()`, `preselect(_:)`, `refreshDocumentsProjects()`, `loadProjectInfo(path:keepingFailure:)` | No close; `signOut()` runs at once |
| Root | `macos/App/Features/Onboarding/OnboardingView.swift` `OnboardingView` | Hosts every phase and the workspace; no confirm |
| Go | `api/ffi/handlers/session.go` `RemoveActiveProject` | Closes the held session (`closeActiveCatalogSession`), then `identity.RemoveActive`: Close project's whole engine half, already wired (`GoStore.removeActiveProject`) |
| Fake | `macos/App/Platform/FakeStore.swift` `removeActiveProject(identityDir:)`, `script` (`wired:`) | Clears `activeProjectDir` only; `heldCatalogProjectDir` stays though Go closes the session; not on `FakeScript` |
| Other mention | `macos/App/Platform/NavigationCoordinator.swift` doc comment | "same pattern as `SignOutCoordinator`" |
| Tests | `macos/ProvenenciaTests/SignOutCoordinatorTests.swift` `signOutAsksFirst`; `OnboardingModelTests.swift` `signOutClearsIdentityActiveAndReturnsUnlockedChooseFile`, `createModeAndSignOutClearTheOpenFailure` | Sign out only |
| Docs | `docs/macos-client-patterns.md` § Catalog session "Leave" (no Close project), § Unsaved work (`SignOutCoordinator.signOut()`); `.agents/skills/use-catalog-session/SKILL.md` Lifecycle "Mac leave" (only `WorkspaceView.onDisappear`); `docs/user-identity-model.md` § 8 (no Close project or Sign out confirm); `docs/deployment-plan/spike-18/unsaved-work.md` lines 33 and 65, `docs/ideas/multiple-windows-and-sync.md` item 4 | Name `SignOutCoordinator`, or say nothing of Close project |

**Precedent.** S18-03 ([#1083](https://github.com/Jake-Robins-Studios/provenencia/pull/1083)) made Sign out ask the check through `SignOutCoordinator.signOut()` and `leaveCheck.leave(step:)`; Close project is the same ask with another step. S18-13 ([#1123](https://github.com/Jake-Robins-Studios/provenencia/pull/1123)) built `load()`'s failure path (`refreshDocumentsProjects()`, `preselect`, `.chooseFile`) and `resetProjectChoice()` for this PR. `NameValueEditorForm`'s split confirm is a `pvConfirm` in the `.irreversible` tone with its copy built at the call site; copy that.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `SignOutCoordinator` becomes `LeaveCommand`, one command; a `LeaveCommands` holder keeps Sign out and Close project, one app-wide object as before (Codebase fit) | S18-03's Next adds named this slot; a later leave is one more `let` | A fifth `CloseProjectCoordinator`; one coordinator with paired fields per command |
| D-2 | `OnboardingView` publishes both commands (§ 6 macOS); `WorkspaceView` publishes neither | It owns the model and every phase, so the menu and the footer take one path; the menu's Sign out is then on wherever the footer's is | Publishing from `WorkspaceView` (never reaches onboarding) |
| D-3 | Sign out's step is the question: `askSignOut()` sets `signOutAsk`; the confirm's Sign out runs `confirmSignOut()` | Working rule (Batch 4): unsaved work first, then the identity | The confirm before the leave check |
| D-4 | `closeProject()` calls `store.removeActiveProject`, then forgets the choice and lands as a click on "I have a file" with the closed folder selected (§ 6 macOS) | The RPC already closes the session and keeps `identity.json`; user, 2026-12-03, selects the closed project; one path with `selectMode(.open)` | A new RPC; `closeCatalogSession` alone (relaunch would reopen it); a hand-written refresh, preselect and read |
| D-5 | One `pvConfirm(item:)` on `OnboardingView`'s root, over every phase; tone `.irreversible` (user, 2026-12-03) | One sheet, as brief SO-1 | One confirm per view |
| D-6 | `askSignOut()` asks in any phase with an identity (home, choose-file, identify); it does nothing while busy, while a question is up, or with no identity; `confirmSignOut()` does nothing with no question up and is the only public way to sign out (`signOut()` becomes private); `closeProject()` does nothing unless `phase.isHome` and not busy | The footer's direct `signOut()` was the defect; a double press asks once | Keeping `signOut()` public |
| D-7 | Close Project in `CommandGroup(after: .saveItem)`, no shortcut (user, 2026-12-03), `.disabled(!closeProject.isAvailable)`. A command whose availability flips at runtime is disabled from an `@Observable` read, as Sign Out has been since S18-03; the "never `.disabled`" note stays with Back and Forward, which no-op at their ends | `.saveItem` is the File group that holds Close, so it lands directly below Close | ⇧⌘W; `.newItem` (above Close) |
| D-8 | The fake's `removeActiveProject` joins `FakeScript` and clears `heldCatalogProjectDir`, as its `signOut` does | Mirrors Go closing the session; working rule "(Batch 11) The fake holds data, not rules": new scripting uses the hook | A hand-written error var |
| D-9 | `OnboardingView`'s `Group` declares, in this order: the Sign out confirm, `.environment(\.pvUnsavedWork, leaveCheck.work)`, then `.workspaceLeaveConfirm(…)` (moved from `WorkspaceView` unchanged). The Sign out confirm and every phase are on the list; the check's own question sits outside it | Working rule (Batch 1) "with nothing held every sheet answers a leave itself" holds for the Sign out confirm; the check never asks its own question; no nil override | The confirm off the list (bends the rule); a nil list around the question; a kit flag on `pvSheet` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `LeaveCommand` *(new name for `SignOutCoordinator`; file `macos/App/Platform/LeaveCommands.swift` (new) by `git mv`)*: `var isAvailable = false`, `var step: () -> Void = {}`, `let leaveCheck`, `func run()` (the body of `signOut()`); `LeaveCommands` *(new)* `@MainActor @Observable final class` in the same file: `let signOut: LeaveCommand`, `let closeProject: LeaveCommand`, `init(leaveCheck:)` | types | `SignOutCoordinator` | Renamed: it was already one generic command; the holder is injected once |
| `WindowCoordinators.leaveCommands` *(renamed from `signOut`)* | property | — | Still four app-wide objects |
| `OnboardingModel.SignOutAsk` *(new)* `struct: Identifiable, Equatable { let id = UUID(); let displayName: String }`; `var signOutAsk: SignOutAsk?` *(new)* | type, property | `WorkspaceLeaveCheck.Ask` | Same snapshot shape, this model |
| `askSignOut()`, `confirmSignOut() async`, `closeProject() async` *(new)* | funcs | `signOut()` | `confirmSignOut` clears `signOutAsk` then `await signOut()`, now private |
| `L10n.Onboarding.signOutConfirmTitle(displayName:)`, `signOutConfirmMessage`, `signOutConfirmKeep`; `L10n.Workspace.closeProject` *(new)* | keys | `L10n.Onboarding.bodySignedIn(displayName:)`, `L10n.Workspace.goBack` | Per-feature keys; the confirm button reuses `L10n.Onboarding.signOut` |
| `LeaveCommandsTests.swift` *(renamed from `SignOutCoordinatorTests.swift`)* | test file | — | Follows the type |

**Builds on.** `WorkspaceLeaveCheck.leave(step:onKeepEditing:)`; `pvConfirm` and `PVSheetChrome`'s entry; `resetProjectChoice()`, `selectMode(_:)` (S18-13); `FakeScript` (S18-39); Go `RemoveActiveProject`.
**Deletes.** `SignOutCoordinator` and `SignOutCoordinatorTests` (renamed); `WorkspaceView`'s `@Environment(SignOutCoordinator.self)`, its Sign out lines in `onAppear` and `onDisappear`, its `.environment(\.pvUnsavedWork, …)` and its `.workspaceLeaveConfirm(…)` (both move to `OnboardingView`); the footer's direct `model.signOut()`; `signOut()`'s public access.
**Next adds.** Another menu leave is one more `let` on `LeaveCommands`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Choose-file from home, signed in, `.open`, a folder selected and read | `OnboardingChooseFileView`, `OnboardingOpenPicker` | S18-13's relaunch failure reaches the same state; a failed read shows its callout |
| Closed project folder gone or damaged when read | `loadProjectInfo` | The `.failed` read and its callout, as a pick |
| The Sign out confirm over the workspace | `WorkspaceView` under a sheet | The page is untouched; a leave closes the clean sheet first (D-9) |
| Menu Sign Out on choose-file and identify | `askSignOut()` | Was off there; the footer already offered it on choose-file |
| `WorkspaceView.onDisappear`'s `closeCatalogSession` after `removeActiveProject` closed it | Go `catalogsession.Close` | An unregistered dir is a no-op (`closeSession(nil)`) |

### Scale

None — no write, list or loop changes.

### Edges

- **Assumptions.** `leave(step:)` returns `.leaves` with nothing unsaved and the caller runs the step (`run()`); on onboarding the list holds no entry but a sheet that is up, so both commands reach their step or the sheet. `resetProjectChoice()` is the one reset of the choice (S18-13).
- **Neighbors.** Discard on "Discard changes?" drops the drafts before the Sign out confirm; Stay signed in then leaves the page without them (rule order; AC-2.3, brief SO-3). A clean sheet up when Sign out is pressed closes, and the confirm shows after it has gone (`PVSheetCloseState.closed()` runs the step). Under the Sign out confirm, a leave (Close Project, ⌘[) closes it first, as every clean sheet.
- **Removed inputs.** Close keeps `session`, `displayName` and the identity file; it drops `activeProjectDir`, `catalogUsers` and the read through `resetProjectChoice()`.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list read from foreign data.

### Schema

None — no catalog change.

### Go core

None — `RemoveActiveProject` already closes the session and forgets the last project.

### FFI

None — `METHOD_REMOVE_ACTIVE_PROJECT` exists.

### macOS

Board frames, in words (brief S18-D4):

- `so-1a` Regular pane 1102 × 900: the Sources list, and over it, attached to the window at the top centre, the kit confirm at its default width: title "Sign out Jane Smith?", the message under it, a sunken footer with Stay signed in (secondary) and Sign out (primary, no glyph).
- `so-1b` Wide pane 2296 × 1440: the same sheet, same width, over the Sources list's Wide frame.
- `so-2` Onboarding window 1366 × 900: choose-file, Create new, signed in as Jane Smith, the same confirm over it.
- `so-3` File menu: Close ⌘W, then Close Project with no shortcut; a copy with Close Project greyed.
- `so-4` "Discard changes?", an arrow "Discard changes", then the Sign out confirm.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Sign out confirm | `pvConfirm(item: $model.signOutAsk, copy:, tone: .irreversible, accessibilityIdentifierPrefix: "onboarding.signOutConfirm", onConfirm: { Task { await model.confirmSignOut() } }, detail: { _ in EmptyView() })` | `OnboardingView`'s `Group`, first of D-9's three, after `.background` and before the toast overlay | Copy built inline from § Strings, as `NameValueEditorForm` does |
| Publishing | `@Environment(LeaveCommands.self) private var leaveCommands` | `OnboardingView` | `.onAppear` sets `signOut.step = { [model] in model.askSignOut() }` and `closeProject.step = { [model] in Task { await model.closeProject() } }`; `.onChange(of: model.researcherLocked, initial: true)` sets `signOut.isAvailable`; `.onChange(of: model.phase.isHome, initial: true)` sets `closeProject.isAvailable` |
| Footer Sign out | `PVButton` ghost, unchanged | `OnboardingChooseFileView` | Calls `leaveCommands.signOut.run()` from `@Environment(LeaveCommands.self)`; keeps `onboarding.signOut` |
| Menu | `Button` in `CommandGroup` | `ProvenenciaApp.commands` | Sign Out calls `coordinators.leaveCommands.signOut.run()`, disabled `!signOut.isAvailable`; Close Project calls `coordinators.leaveCommands.closeProject.run()` per D-7, `Text(L10n.Workspace.closeProject)` |

Model sketch:

```swift
func closeProject() async {
    guard phase.isHome, !isBusy, let dir = activeProjectDir else { return }
    isBusy = true
    error = nil
    defer { isBusy = false }
    do {
        try await store.removeActiveProject(identityDir: identityDir().path)
    } catch {
        present(error)
        return
    }
    resetProjectChoice()
    selectedProject = URL(fileURLWithPath: dir)
    phase = .chooseFile
    await selectMode(.open)
}
```

`askSignOut()`: `guard !isBusy, signOutAsk == nil, let session else { return }`, then `signOutAsk = SignOutAsk(displayName: session.displayName)`.

States: a closed folder that fails to read shows S18-13's callout. Accessibility: the confirm is the kit's (cancel focus first, Return on Sign out for the irreversible tone); the menu item is native.

### Strings

L10n keys *(new)*:

| Key | Accessor | English |
| --- | --- | --- |
| `onboarding.signOut.confirmTitle` | `L10n.Onboarding.signOutConfirmTitle(displayName:)` | Sign out %@? |
| `onboarding.signOut.confirmMessage` | `L10n.Onboarding.signOutConfirmMessage` | This Mac forgets who you are. Your projects stay as they are, and opening one lets you continue as yourself. |
| `onboarding.signOut.confirmKeep` | `L10n.Onboarding.signOutConfirmKeep` | Stay signed in |
| `workspace.menu.closeProject` | `L10n.Workspace.closeProject` | Close Project |

The confirm button is `L10n.Onboarding.signOut` ("Sign out"). Removed: none.

## 7. Steps

**STEP-1 — Two leave commands**
Files: `macos/App/Platform/SignOutCoordinator.swift` → `LeaveCommands.swift` (new, by `git mv`), `macos/App/App/WindowCoordinators.swift`, `macos/App/App/ProvenenciaApp.swift` (Sign Out's call and `.disabled` only), `macos/App/Features/Workspace/WorkspaceView.swift`, `macos/App/Platform/NavigationCoordinator.swift` (doc comment), `macos/ProvenenciaTests/SignOutCoordinatorTests.swift` → `LeaveCommandsTests.swift` (new, by `git mv`). Skill: `add-swift-test`.
Do: D-1, Codebase fit. `WindowCoordinators` keeps four objects; `environment(_:)` injects `leaveCommands` (not the list: D-9). Rewrite the doc comments the rename carries: `LeaveCommand`'s (no "the workspace publishes", no "menu only": the footer has Sign out), `WindowCoordinators`' (onboarding publishes), `NavigationCoordinator`'s mention. `ProvenenciaApp`'s Sign Out reads `signOut.isAvailable`. `WorkspaceView` drops its Sign out publishing (Deletes); the menu stays working through STEP-3, since `OnboardingView` publishes it then; until then the item is off, which the step's check accepts. T-1.
Check: `xcodebuild test -scheme Provenencia -only-testing:ProvenenciaTests/LeaveCommandsTests` passes; `rg -n "SignOutCoordinator" macos` finds nothing; `-only-testing:ProvenenciaTests/WorkspaceLeaveCheckTests` passes.

**STEP-2 — Close project and the Sign out question in the model**
Files: `OnboardingModel.swift`, `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/OnboardingModelTests.swift`. Skills: `use-catalog-session`, `add-swift-test`.
Do: D-3, D-4, D-6 (but `signOut()` stays internal until STEP-3 moves the footer), D-8, the model sketch. `signOutClearsIdentityActiveAndReturnsUnlockedChooseFile` and `createModeAndSignOutClearTheOpenFailure` sign out through `askSignOut()` then `confirmSignOut()`. `CoreMethod.removeActiveProject` joins `script`'s `wired:` and `removeActiveProject` takes `identityDir` (no `_` label) and calls `try await script.enter(CoreMethod.removeActiveProject, identityDir)` first. T-2 to T-5.
Check: `xcodebuild test -scheme Provenencia -only-testing:ProvenenciaTests/OnboardingModelTests` passes.

**STEP-3 — The confirm, the footer and the publishing**
Files: `OnboardingView.swift`, `OnboardingChooseFileView.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-2, D-5, D-9, § 6 macOS table, § 6 Strings (the three onboarding keys); T-6; then `signOut()` becomes private (D-6). Nothing resets the commands on `OnboardingView`'s disappear: it is the window's root. The accessibility prefix and the L10n keys are independent names.
Check: the app builds with no warning; manual check 4, 5 and 6.

**STEP-4 — File ▸ Close Project**
Files: `ProvenenciaApp.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-7; `L10n.Workspace.closeProject`.
Check: manual check 1 to 3.

**STEP-5 — Docs and version**
Files: `docs/macos-client-patterns.md` (§ Catalog session "Leave": Close project's `removeActiveProject`; § Unsaved work: `LeaveCommands` `signOut` and `closeProject`, the Sign out confirm after the check, the list set at the window's root), `.agents/skills/use-catalog-session/SKILL.md` (Lifecycle "Mac leave" and "Also close": Close Project calls `removeActiveProject`, then the workspace's `onDisappear` close is a no-op), `docs/user-identity-model.md` § 8 (a paragraph after the unreadable-file one: Close project forgets the last project and keeps the identity; Sign out asks, then removes the identity and the last project; projects stay), `docs/deployment-plan/spike-18/unsaved-work.md` lines 33 and 65 (the type's new name only; line 54 already lists Close project), `docs/ideas/multiple-windows-and-sync.md` item 4 (the new name); `.agents/skills/add-workspace-location/SKILL.md`, the doc comments of `WorkspaceLeaveCheck` (type and `leave(step:onKeepEditing:)`), `PVSheet.swift`'s header, `PVUnsavedWork.swift`'s `pvUnsavedWork` ("set by `OnboardingView`"), `workspaceLeaveConfirm`'s doc (the window's question is on `OnboardingView`) and `WorkspaceView`'s ("Leave closes the session"): each list of leaves names Close project; `VERSION`, `core/version.go`, `MARKETING_VERSION`; `completed.md`, `deployment-plan.md`, this plan, `design/`.
Do: per the Definition of done. The version is the next minor over `main` at merge.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `LeaveCommandsTests.swift` `eachCommandAsksFirst(command:)` *(renamed from `signOutAsksFirst`, `@Test(arguments: [\LeaveCommands.signOut, \.closeProject])`; a fresh `LeaveCommands(leaveCheck:)` per case, both steps set)* | `signOutAsksFirst`'s cases, each on the command under test: nothing unsaved runs its step once and holds nothing; a dirty draft holds `.leaveWorkspace`, Discard runs the step and discards the draft, Keep editing runs nothing; a sheet with nothing held runs the step; a held leave and a sheet refuse and keep `.back`. The other command's step never runs | D-1, AC-1.2, AC-2.3 |
| T-2 | Swift | `OnboardingModelTests.swift` `closeProjectKeepsTheIdentityAndSelectsTheProject` *(new)* | Home as `loadWithIdentityAndExistingActiveDirShowsHome` builds it (`makeFolders()`, *Robins Family.provenencia* with `touchCatalog`, `FakeStore(identity: jane, activeProjectDir:)`, `projectInfos` seeded, `await model.load()`); `closeProject()` → `.chooseFile`, `researcherLocked`, `store.identity` set, `store.activeProjectDir == nil`, `store.script.calls(CoreMethod.removeActiveProject).count == 1`, `mode == .open`, `selectedProject?.path` the folder's `path`, `project?.folderName == "Robins Family.provenencia"`, `canContinue` | AC-1.1, D-4, D-8 |
| T-3 | Swift | `OnboardingModelTests.swift` `closeProjectThatFailsStaysInTheProject` *(new)* | `script.fail(CoreMethod.removeActiveProject, …)`; `closeProject()` → `phase.isHome`, `model.error != nil`, `activeProjectDir` unchanged | AC-1.4 |
| T-4 | Swift | `OnboardingModelTests.swift` `askSignOutNamesTheResearcherOnce` *(new)* | Home as Jane: `askSignOut()` → `signOutAsk?.displayName == "Jane Smith"` (the fixture's name); again → same `id`; `confirmSignOut()` → `signOutAsk == nil`, `session == nil`; `askSignOut()` now → nil | AC-2.2, AC-2.5, AC-2.6, D-6 |
| T-5 | Swift | `OnboardingModelTests.swift` `closeProjectOnlyFromHome` *(new)* | `.chooseFile` with identity: `closeProject()` → `store.script.calls(CoreMethod.removeActiveProject).isEmpty`, phase unchanged | D-6, AC-1.5 |
| T-6 | Swift | `macos/ProvenenciaTests/WorkspaceNavigationTests.swift` `windowRootOwnsTheListAndTheQuestion` *(new, beside `WorkspaceLeaveGuardInstallTests`, hosted with `hostInBorderlessWindow`)* | `OnboardingView` at home on the fake: a page entry added under it lands in `leaveCheck.work`; with `leaveCheck.ask` set, the question's sheet adds no entry; the Sign out confirm up adds one | D-9, AC-1.2, AC-2.5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `OnboardingModelTests` (sign out and relaunch), `WorkspaceLeaveCheckTests`, `AppLaunchTests`, `CatalogSessionStoreTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `SignOutCoordinator`, `SignOutCoordinatorTests`, `signOutAsksFirst`, `coordinators.signOut` and `isAvailable` on the coordinator `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `docs/ideas/` and `L10n.swift` with no hit left (`docs/deployment-plan/` keeps its history), and `rg -n "the window's close and Sign out|Quit, the window's close, Sign out" .agents docs/*.md macos/App` shows each hit naming Close project; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] UI matches the brief inventory; no new kit primitive
- [ ] Version bump: next minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief S18-D4 moved to design/archive/ and design/README.md updated
- [ ] Domain docs updated: macos-client-patterns.md, user-identity-model.md § 8, use-catalog-session, unsaved-work.md § 2
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project *Smith Family.provenencia* with a few Sources, signed in as yourself.

1. In the workspace, File ▸ Close Project sits below Close, with no shortcut. Choose it: choose-file, "I have a file", the project selected with its card, signed in. Continue, then your name: the workspace again (AC-1.1, AC-1.3).
2. Decide one Promote row, then Close Project: "Discard changes?". Keep editing, then again with Discard (AC-1.2). With "Discard changes?" up, Sign out beeps and the question stays. On choose-file, File ▸ Close Project is off (AC-1.5).
3. Close Project, quit, relaunch: choose-file, signed in, Create new (AC-1.6).
4. Open the project. Provenencia ▸ Sign out: the confirm. Stay signed in; then again, press Return: choose-file, nobody signed in (AC-2.1, AC-2.2).
5. Open the project as yourself, decide a Promote row, Sign out: "Discard changes?" first; Keep editing shows no second sheet; again, Discard: the Sign out confirm shows. Stay signed in: on Promote, nothing decided (AC-2.3).
6. Close Project, then the footer's Sign out, then the menu's while the confirm is up: one confirm (AC-2.4, AC-2.5).
7. Open Add Source (clean), then Sign out: the sheet closes and the confirm shows.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The Sign out confirm is presented while the window's "Discard changes?" slides out | Manual check 5; a stop condition below |
| A workspace call still running when Close Project reads the folder fails it as "open in another app" | S18-15 closes before it forgets; manual check 1 on a quiet workspace |

**Stop and report if:**

- After Discard on "Discard changes?", the Sign out confirm does not show, or shows and closes at once (manual check 5).
- `RemoveActiveProject` no longer closes the held session or no longer keeps `identity.json`.
- `WorkspaceLeaveCheck.leave(step:onKeepEditing:)` no longer returns `.leaves` for an empty list.
- `CommandGroup(after: .saveItem)` does not place Close Project in the File menu below Close.
- The board draws a state the ACs do not hold, or copy other than § 6 Strings.

## 12. Open questions

None.

## 13. PR

**Title:** S18-14 — Close project, and Sign out asks first
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-14-close-project-and-sign-out-asks.md`.
