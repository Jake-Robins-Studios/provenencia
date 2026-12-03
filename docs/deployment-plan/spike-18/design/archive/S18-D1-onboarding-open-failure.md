# S18-D1 — Onboarding choose-file: a project that could not be opened

**Kind:** Claude Design board (**enhancement** of the onboarding choose-file frames: one failure state of the "I have a file" picker. Extend those frames; the page's header, mode cards and footer are unchanged)
**Spike:** Provenencia Spike 18, Batch 4 — Opening and closing a project
**View:** onboarding choose-file
**Implements later as:** PR **S18-13**
**Board:** agreed 2026-12-03 (user). [Onboarding board](https://claude.ai/artifact/Dh94K3iS3PkVajUWUqQcDG), page *Onboarding Flow*, section *S18-D1*: frames `of-1a` (Regular), `of-1b` (Wide), `of-2` (Try again reading), `of-3` (Reasons). The board follows the brief's requirements and § 2.1 copy word for word; no board decision differs
**Review:** with the plan, in [`../prs/S18-13-open-failure-stays-on-choose-file.review.md`](../../prs/S18-13-open-failure-stays-on-choose-file.review.md)
**Depends on:** S18-34 (landed #1087): a danger callout speaks by default; S18-39 (landed #1103): the fake scripts `projectInfo`'s failure
**Related:** working rule "(Batch 4) The workspace mounts only on an opened project" in [`../deployment-plan.md`](../../deployment-plan.md#batch-4--opening-and-closing-a-project); audit H9, L36, L38 in [`../app-audit.md`](../../app-audit.md); [`macos-client-patterns.md` § 9](../../../../macos-client-patterns.md#9-window-widths-regular-and-wide); the read-failed callout of [S18-D3](archive/S18-D3-source-page-read-failure.md)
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

This brief is an **enhancement**: add one failure state to the onboarding choose-file frames. The header, the two mode cards, the picker row and the footer are unchanged. Onboarding has no sidebar: its pane is the whole window, so draw it at 1366 × 900 (Regular) and 2560 × 1440 (Wide).

## 1. Objective

Today, when the project Provenencia opened last time cannot be opened on the next launch (its file is damaged, it was saved by a newer version, or another app holds it), the app enters the workspace anyway and every page fails; the only way out is Sign out, which forgets who the researcher is (audit H9). The failure itself is a five-second toast that says "catalog" (L36, L38). Picking a folder by hand that cannot be opened has the same toast over a blank project card.

This board draws one state for both: choose-file in "I have a file" mode, the folder selected in the picker, and in place of the project card an error that names the folder, says why, and says what to do, with **Try again**. The workspace is never entered on a project that did not open.

**What stays.** A folder that is missing on relaunch keeps its toast ("The last project could not be found. Create or open a project."). A failure on the "Who are you in this file?" step, on create, or on Sign out keeps its toast. The project card (label, created, updated, last edited by) for a folder that opened.

## 2. Domain facts

| Fact | Detail |
| --- | --- |
| Choose-file | One centered form column (the form measure): the title "Welcome to Provenencia" and a line saying who is signed in; two mode cards, **Create new** and **I have a file**; under "I have a file", the **Project folder** label, a Select of the project folders in Documents with a **Choose…** button beside it, then the selected project's card; the footer with **Sign out** (ghost, left) and **Continue** (primary, right) |
| Relaunch | On launch the app reopens the last project. If it opens, the workspace shows. If it fails, the app forgets it as the last project and shows choose-file in "I have a file" mode with that folder selected and this state |
| Picking a folder | Choosing a folder from the Select or with Choose… reads it at once to show its card. If that read fails, this same state shows |
| Why it fails | The engine's reason, one sentence each (§ 2.1). Another app or another copy of Provenencia holding the project is the one a researcher can usually fix without help |
| Try again | Reads the selected folder again. While it reads, its button shows a spinner and the error stays. On success the error goes and the project card shows; **Continue** then goes to "Who are you in this file?" as for any folder. On failure the error stays, is spoken again, and the keyboard stays on Try again |
| Continue | Off while the error shows: there is nothing to continue into. Choosing another folder, or Create new, is always open |
| Spoken | The error is spoken by VoiceOver when it appears, including at launch |

### 2.1 Copy

| Where | Text |
| --- | --- |
| Error title | “Smith Family.provenencia” could not be opened |
| Error message | The reason's sentence, then: "Choose another project, or create a new one." (Try again is the button) |
| Button | Try again |
| Reason: another app holds it | This project is open in another app or another copy of Provenencia. Close it there. |
| Reason: not a project | This folder does not hold a Provenencia project. |
| Reason: newer version | This project was saved by a newer version of Provenencia (format 99). Update Provenencia to open it. |
| Reason: database does not match | This project’s database does not match this version of Provenencia. |
| Reason: could not update | Provenencia could not update this project to this version. |
| Reason: anything else | Something went wrong. Please try again. (the engine's catch-all, as it reads everywhere) |

### 2.2 What this board is not

- The missing-folder toast, or any other onboarding toast.
- Close project or the Sign out confirm (S18-D4).
- A new look for the project card, the mode cards or the footer.
- The "Who are you in this file?" step.
- The workspace.

## 3. Implementation gate

| PR | Ships | Not that PR |
| --- | --- | --- |
| **S18-13** | OF-1 – OF-5, OF-W1 on choose-file | Anything in § 2.2 |

---

## 4. Requirements

| ID | Requirement |
| --- | --- |
| OF-1 | **The failure state.** "I have a file" is the selected mode. The Select shows the folder that failed. Where the project card sits, one danger Callout: § 2.1's title naming the folder, the reason and the way forward as its message, and one small secondary **Try again** button in the callout. No project card and no toast. |
| OF-2 | **Try again reading.** Try again shows its spinner; the callout stays where it is. |
| OF-3 | **Try again succeeded.** The callout goes; the project card shows in its place, as for any folder that opened. Continue is on. |
| OF-4 | **Continue.** Off while the callout shows. The footer is otherwise unchanged (Sign out, the busy spinner, Continue). |
| OF-5 | **Leaving the state.** Choosing another folder in the Select or with Choose… reads that folder: the callout goes, and comes back only if that folder fails too, naming it. Choosing Create new hides the picker and the callout with it. |
| OF-W1 | **Wide.** The form column keeps its measure and is centered in the window, as today; the callout keeps the column's width. Onboarding has nothing to put in a second column. |

### 4.1 Wide layout

| View | Regular (window below 1600 pt) | Wide (window 1600 pt and up) | What moves where |
| --- | --- | --- | --- |
| Choose-file, project could not be opened | The form column, the callout under the picker row | The same column, centered | Nothing: the form keeps its measure |

---

## 5. Suggested frames

**Data** (invent every record). Signed in as **Jane Smith**. Documents holds **Smith Family.provenencia** and **Robins Family.provenencia**. Smith Family is the one that fails, with the "another app holds it" reason.

| Frame | Requirement | Draw |
| --- | --- | --- |
| `of-1a` | OF-1, OF-4 | Regular 1366 × 900: choose-file, "I have a file" selected, Smith Family in the Select, the callout, Continue off |
| `of-1b` | OF-W1 | Wide 2560 × 1440: the same, centered |
| `of-2` | OF-2 | The callout alone with Try again's spinner (one small section, not a whole page) |
| `of-3` | — | The reasons of § 2.1, each as the callout alone, in one small labeled section "Reasons" |

OF-3 and OF-5 end in frames the board already has (the project card; Create new). Do not draw them again.

---

## 6. UI building-block inventory

| Building block | Layer | Status | Home | Notes |
| --- | --- | --- | --- | --- |
| Retry callout | Component | Ship | `macos/App/DesignSystem/Components/Callout/PVRetryCallout.swift` `PVRetryCallout` | The error and Try again, as the Source page's read-failed callout (S18-D3). A danger Callout with one small secondary Try again; speaks on each new failure. Not a Callout plus a local Button |
| Open picker | Snowflake | Extend | `macos/App/Features/Onboarding/OnboardingOpenPicker.swift` `OnboardingOpenPicker` | Shows the callout in the project card's place |
| Project card | Snowflake | Ship | `macos/App/Features/Onboarding/OnboardingProjectMetaLines.swift` `OnboardingProjectMetaLines` | Unchanged; not shown while the callout shows |
| Mode cards | Snowflake | Ship | `OnboardingFileChoice` | Unchanged |
| Footer | Snowflake | Ship | `OnboardingFooter` with `PVButton` | Unchanged; Continue is off (OF-4) |
| Toasts | Component | Ship | `PVToastStack` in `OnboardingView` | Unchanged for every other failure; this state shows none |

**Non-goals.** No new kit component. No EmptyState or illustration for the failure: a failure is a Callout. No second button in the callout (Choose… and Create new are already on the page). No placeholder project card under the callout.

---

## 7. Handoff

When the board is agreed: record the frames and any board decision (copy, placement) on the **Board** line here and in [`README.md`](../README.md). S18-13's plan copies OF-1 – OF-5, OF-W1, the copy and the inventory, and moves from `Blocked — on board S18-D1` to `Planned`. When S18-13 lands, this brief moves to the spike's design archive.

### Claude Design — when you are done: distill the board

After this brief's frames are drawn, tidy the **whole board** before you hand it back. The board shows the current design, not how it got there. Aim for the smallest board that still shows every view, state and message a builder needs.

1. **One current frame per view and state.** Where an earlier brief's frame and this brief's frame show the same view in the same state, keep the current one and delete the older. Do not keep before/after pairs or one copy per brief.
2. **Delete repeats.** Delete a frame that differs from another only in sample data, or in a detail another frame already shows.
3. **Draw a variant at the size of what changes.** When several states differ in one piece (a toast, a callout, a badge, a row, a field's error), keep **one** full frame that shows where that piece sits, and draw the variants as that piece alone in a small labeled section, e.g. "Error messages" listing each toast once. Do not repeat the whole page, sheet and toast once per message.
4. **Keep both widths, not every state twice.** Each view keeps one Regular and one Wide frame. Draw a state at Wide only when Wide arranges it differently.
5. **Keep what nothing else shows.** Do not delete a view, state or message that no other frame on the board still shows, even if no brief mentions it any more.
6. **Label what is left.** Each frame and section names its view and state. Order the board by view, then by state.
