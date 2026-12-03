# S18-D4 — Sign out asks; Close project

**Kind:** Claude Design board (**enhancement** of the workspace and onboarding frames: one confirm over each, and one menu item. Extend those frames; nothing under the confirm changes)
**Spike:** Provenencia Spike 18, Batch 4 — Opening and closing a project
**View:** the Sign out confirm (one sheet, over the workspace and over onboarding choose-file); the File menu's Close Project
**Implements later as:** PR **S18-14**
**Board:** agreed 2026-12-03 (user). [Main Application Layout board](https://claude.ai/artifact/1UzGb9TQCd7ZQrmuAN5AY8), page *Workspace Chrome*, Part 5 *S18-D4*: frames `so-1a` (Regular), `so-1b` (Wide), `so-2` (over choose-file), `so-3` (File menu), `so-4` (after "Discard changes?"). Board notes: the sheet is centred on the pane in the frames (the app centres it on the window); so-2's backdrop is the Onboarding board's choose-file markup
**Review:** with the plan, in [`../prs/S18-14-close-project-and-sign-out-asks.review.md`](../../prs/S18-14-close-project-and-sign-out-asks.review.md)
**Depends on:** S18-01 (landed #1075) and S18-03 (landed #1083): the window's leave check and its "Discard changes?"; S18-13 (landed #1123): choose-file's open picker and project card
**Related:** working rules "(Batch 4) Close project keeps the identity; Sign out asks" and "(Batch 1) Every way of leaving asks one check, which holds one step" in [`../deployment-plan.md`](../../deployment-plan.md#batch-4--opening-and-closing-a-project); audit H9 in [`../app-audit.md`](../../app-audit.md); [`user-identity-model.md` § 8](../../../../user-identity-model.md#8-mvp-lifecycle); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide)
**Design system layers:** [`docs/design-system-layers.md`](../../../../design-system-layers.md)
**Skill:** [`add-design-brief`](../../../../../.agents/skills/add-design-brief/SKILL.md); [`add-ui-component`](../../../../../.agents/skills/add-ui-component/SKILL.md)

Paste this entire document into Claude Design as the requirements for one board. This file is the whole prompt.

### Claude Design — do this first (in order)

Work **in place** on this board. Do not fork a parallel copy of the surface.
- **Rethink** (this brief says replace): throw away the old frames. Do not keep a before/after to ship.
- **Enhancement**: add to the existing frames. Do not start a second composer / graph / page.

1. **Clear this board’s local design-system cache.** Claude Design keeps a stale pack; drawing against it invents local copies of kit controls.
2. **Delete this board’s reference** to the design-system bundle.
3. **Pull a fresh copy** of the Provenencia design system from the main project. Do not continue until the fetched kit lists current components. If the kit looks stale or empty, delete the cache and refetch. Do **not** draw a replacement kit locally.
4. **Compose from that kit.** Instance existing components. Reach for a **bespoke / local** control only when the use is truly this domain. One call site is not a new design-system primitive.

**Reach for (kit).** Instance these first. The **UI building-block inventory** later in this brief names the snowflakes and which kit piece each situation should use.

| Situation | Use |
| --- | --- |
| Labeled value, textarea, or trailing control | Field + TextArea / Input |
| Primary / secondary / ghost action | Button; icon-only → IconButton |
| Choose one from a short list | Select |
| Searchable pick | ComboBox |
| Warning, error, or inline hint | Callout |
| Page- or pane-level empty | EmptyState |
| Confirm replace or destroy | Confirm (`item:` snapshot, not a Bool) |
| Resource delete with inbound check | DeleteImpact recipe (S8-D9 / **S8-13**) — confirm if allowed, notice if blocked |
| Short create / edit form | FormDialog |
| Status / count / polarity mark | Badge; compact token → Chip |
| Cover or file thumb | Thumbnail |
| Grouping / raised or sunken row | Card |
| Section title | SectionHeader |
| Transient after-save notice | Toast |
| Native menu of actions | ContextMenu |
| Record or detail page at Regular and Wide | Page columns |
| Choose one of a few options inline | Segmented control (ChipGroup segmented) |

Do **not** invent a local Field, Button, Card, Select, Callout, or Confirm.

### Two widths — draw both

The window opens at 1366 × 900pt but is often stretched across a large monitor.
Every view has two width classes, measured on the view's own pane (the window
minus the sidebar), not the screen. A view with a side pane (an inspector, a detail
pane) plans that pane inside its Wide frame:

- **Regular** — pane below 1600pt. Draw the pane at 1102 × 900 (the default 1366pt window minus the open sidebar).
- **Wide** — pane 1600pt and up. Draw the pane at 2296 × 1440 (a 2560pt window minus the sidebar).

Draw only the view's own pane. Do not draw the app's sidebar, its navigation items or the window's title bar: they are not part of the board. A frame that needs the toolbar (breadcrumbs, Back and Forward) says so in the brief, and draws only the toolbar above the pane.

Rules for Wide:

1. **The extra space does a job.** Show more at once: a second column of supporting content, the detail beside its list, more grid or table columns, an inspector docked open. If the view truly has nothing to add, center its content. Content jammed to one side with empty space beside it is never the Wide design.
2. **Readable things keep their measure.** Prose, forms and the primary column keep their Regular maximum widths, unless the section opts into Page columns' full-width mode (`primaryFill`: at Wide, with no secondary, the primary fills the pane between the gutters and the header keeps its band; with `fillSplitSideMax` the primary and the band are the main-and-side group the page lays out inside it, as the Source page does); its text still keeps its measure. Wide adds columns; it does not stretch text or fields.
3. **Fill the width only with something useful.** A list, table, grid or canvas takes the extra width when Wide has more to show in it: more columns, more cards, the detail beside the list. When it has nothing more to show, it keeps a maximum width (1600pt of content for a list) and is centered, with the page gutters outside it. Empty space stretched between a row's columns is never the Wide design. Cards keep their size and add columns.
4. **Same content, same actions.** Width changes arrangement only. Anything in the Wide second column is stacked below, in an inspector, or behind a disclosure at Regular.
5. **Crossing the line keeps state.** Selection, scroll position, focus and unsaved edits survive a resize across 1600.
6. **Past every column's maximum, center the group.** Page gutters are never narrower than at Regular; they take what is left.

Draw the **Regular** and **Wide** frame of each view side by side, using the same kit pieces in both.

This brief is an **enhancement** of the main application layout board: add one confirm sheet over the workspace's Sources list frames, and one menu item, in a section *S18-D4*. For `so-2`, place an instance of onboarding choose-file from the Onboarding board as the backdrop; do not redraw choose-file here. Draw nothing new under the sheet. Onboarding has no sidebar: its pane is the whole window (1366 × 900 Regular, 2560 × 1440 Wide). Over the workspace, draw the pane only, as the Two widths rules say.

## 1. Objective

Today the only way out of an open project is **Sign out**, and Sign out runs at once: this Mac forgets who the researcher is, with no question (audit H9). This board adds two things:

- **Close Project**, a menu command that returns to choose-file and keeps the researcher signed in. It asks about unsaved work as every leave does, and has no confirm of its own: nothing is lost.
- **A Sign out confirm**, the kit's confirm sheet, which says what Sign out does and does not do. It shows after the window's "Discard changes?" when there is unsaved work, and at once when there is none. It is the same sheet whether Sign out comes from the app menu over the workspace or from the footer of onboarding's choose-file.

**What stays.** The window's "Discard changes?" and its copy. Choose-file's header, mode cards, open picker, project card and footer. The Sign out button in choose-file's footer and the Sign Out item in the app menu, with their labels. What Sign out does once confirmed.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Sign out | Removes this Mac's identity file and forgets the last project. The projects and everything in them stay. Opening a project afterwards offers the researcher's own User from it ("Continue as …") |
| Close Project | Forgets the last project and closes it. The identity stays, so choose-file still says who is signed in, and the researcher can open the same or another project at once |
| Where Sign out is | The app menu (Provenencia ▸ Sign out), while a researcher is signed in, in the workspace and on onboarding; choose-file's footer (ghost button, left), while a researcher is signed in |
| Where Close Project is | The File menu, directly below Close. On only while a project is open. No keyboard shortcut (user, 2026-12-03): ⌘W beside it quits this one-window app |
| Unsaved work first | Each leave asks the window's one check. With unsaved work, its "Discard changes?" names it. Discard changes discards it and goes on to the next step: for Close Project the close, for Sign out the Sign out confirm. Keep editing ends the leave; nothing else shows |
| Return | In the Sign out confirm, Return signs out (the kit's `irreversible` tone, as merging two people: nothing is lost, user 2026-12-03). Escape and Stay signed in close the sheet |
| After Close Project | Choose-file, "I have a file" selected, the project just closed selected in the Select with its card (user, 2026-12-03). Continue goes to "Who are you in this file?" as for any folder |
| After Sign out | Choose-file as on a new Mac: Create new, nobody signed in (unchanged) |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Confirm title | Sign out Jane Smith? |
| Confirm message | This Mac forgets who you are. Your projects stay as they are, and opening one lets you continue as yourself. |
| Confirm button | Sign out |
| Cancel button | Stay signed in |
| File menu item | Close Project |

### 2.2 What this board is not

- The window's "Discard changes?" (unchanged), or any page under the sheet.
- A project switcher in the sidebar, a recent-projects list, or a Close button in the window's chrome.
- A confirm for Close Project.
- A toast after Close Project or Sign out.
- The "Who are you in this file?" step.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S18-14** | SO-1 – SO-6, SO-W1 | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| SO-1 | **The Sign out confirm.** The kit's Confirm sheet at its default width, attached to the window as every sheet: § 2.1's title naming the signed-in researcher, its message, and a footer with **Stay signed in** (secondary) and **Sign out** (primary, the irreversible tone: no trash glyph, Return presses it). No detail slot. |
| SO-2 | **Over the workspace.** Sign out from the app menu with nothing unsaved shows SO-1 over the workspace page as it is. Stay signed in closes it and the page is as it was. |
| SO-3 | **After unsaved work.** With unsaved work, the window's existing "Discard changes?" shows first. Discard changes: it closes and SO-1 shows; the discarded work stays discarded whatever SO-1's answer. Keep editing: it closes and SO-1 does not show. |
| SO-4 | **Over onboarding.** Choose-file's footer Sign out shows the same SO-1 over choose-file. Sign out lands on choose-file as on a new Mac; Stay signed in leaves choose-file as it was. |
| SO-5 | **Close Project.** A File menu item below Close, on only while a project is open, with no shortcut. With unsaved work it shows the window's "Discard changes?" first. It shows no confirm and no toast. |
| SO-6 | **After Close Project.** Choose-file in "I have a file" mode, signed in as before ("Signed in as Jane Smith"), the project just closed selected in the Select and its card below it, Continue on. The Onboarding board has this state (choose-file, "I have a file", a project's card): do not draw it here. |
| SO-W1 | **Wide.** The confirm keeps its width and sits where every sheet does, at the top centre of the window; the page under it is the page's own Wide frame. Choose-file keeps its centred column at Wide, as today. A sheet has nothing to put in a second column. |

### 4.1 Wide layout

| View | Regular | Wide | What moves where |
| --- | --- | --- | --- |
| Sign out confirm over the workspace | The sheet over the Sources list's Regular pane | The same sheet, same width, over the Sources list's Wide pane | Nothing: a sheet keeps its width |
| Sign out confirm over choose-file | The sheet over choose-file's centred column | No Wide frame: the same sheet over the same centred column | Nothing |

---

## 5. Suggested frames

**Data** (invent every record). Signed in as **Jane Smith**. The open project is **Smith Family.provenencia**, showing its Sources list with a dozen Sources.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `so-1a` | SO-1, SO-2 | Regular pane 1102 × 900: the Sources list with the Sign out confirm over it |
| `so-1b` | SO-W1 | Wide pane 2296 × 1440: the same, over the Sources list's Wide frame |
| `so-2` | SO-4 | Regular window 1366 × 900: choose-file (Create new selected, signed in as Jane Smith) with the same confirm over it |
| `so-3` | SO-5 | The File menu alone in a small labeled section: Close ⌘W (its only item today), then Close Project with no shortcut. A second copy with Close Project greyed, labeled "No project open" |
| `so-4` | SO-3 | A small labeled flow section: the window's "Discard changes?" alone, an arrow labeled "Discard changes", then the Sign out confirm alone. One copy, not over a page |

SO-6 ends in a frame the Onboarding board already has (choose-file, "I have a file", a project's card). Do not draw it on this board.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Sign out confirm | Component | Ship | `macos/App/DesignSystem/Components/Confirm/PVConfirm.swift` `pvConfirm(item:…)`, `PVConfirmTone.irreversible` | SO-1. The kit's Confirm with new copy. Not a FormDialog, an alert or a local panel |
| The window's "Discard changes?" | Recipe | Ship | `macos/App/Features/Workspace/WorkspaceNavigation.swift` `workspaceLeaveConfirm` | Unchanged; SO-3 only orders it before SO-1 |
| Close Project | Native menu | Extend | `macos/App/App/ProvenenciaApp.swift` `commands` | One more command in the app's menu commands (in the File menu; Sign Out and Back sit in their own menus). Not a button in the window |
| Choose-file footer Sign out | Snowflake | Ship | `macos/App/Features/Onboarding/OnboardingChooseFileView.swift` `OnboardingFooter` with `PVButton` ghost | Unchanged; it now shows SO-1 first |
| Open picker and project card | Snowflake | Ship | `OnboardingOpenPicker`, `OnboardingProjectMetaLines` | SO-6 uses them as they are |

**Non-goals.** No new kit component and no new confirm tone. No detail under the confirm's message (no identity chip, no project list). No Close button in the window.

---

## 7. Handoff

When the board is agreed: record the frames and any board decision (copy, placement) on the **Board** line here and in [`README.md`](README.md). S18-14's plan copies SO-1 – SO-6, SO-W1, the copy and the inventory, and moves from `Blocked — on board S18-D4` to `Planned`. When S18-14 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
