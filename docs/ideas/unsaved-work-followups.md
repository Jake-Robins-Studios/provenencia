# Unsaved work follow-ups

**Status:** idea only, not on the roadmap. What Spike 18's unsaved-work batch ([decisions](../deployment-plan/archive/spike-18/README.md#decisions)) and Spike 20's S20-10 leave.

## Sign out and Close project discard drafts before their own question

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L8), parked 2026-12-07. Sign out and Close project ask two questions in a row when there is unsaved work: first the leave check's "Discard changes?", then their own "Sign out?" or the close. The first Discard drops the drafts at once (`WorkspaceLeaveCheck.discard`, `WorkspaceLeaveCheck.swift:232`; the step it then runs is the second question, `WindowCoordinators.swift:31`). A researcher who answers Discard and then cancels the sign-out is still in the project with the drafts gone.

S18-14 chose this order on purpose (AC-2.3): one check for every way of leaving, then the command's own confirm. Changing it is a product call:

- **One question.** The sign-out confirm names the unsaved work itself, and nothing is discarded until it is answered.
- **Discard last.** The leave check holds the drafts until the second question is answered, and drops them only when the leave goes ahead.

Either way the sheets that ask for themselves, and the composer, keep their own question.

## Close project's busy state is untested

`LeaveCommandsTests.leaveCommandsFollowTheModel` checks that Sign out and Close project are available after the model loads, but not that they are off while `OnboardingModel.isBusy`. The case was skipped for want of a store hold, and `FakeStore`'s scripting hook now holds a call. (S18-18)

## The Property create sheet keeps its draft in view state

Found by S20-10's plan review (2026-12-11). `PropertiesCreateHost` in `macos/App/Features/Properties/PropertiesView.swift` holds the form in `@State private var draft` beside `PropertiesModel.draft`, and reads dirty as `draft != model.draft`. [`macos-client-patterns.md`](../macos-client-patterns.md) says an editor's draft lives in the section model, never in view state, and names only the Properties identity editor as an exception. Moving the sheet's form into the model, as `SourcesModel` holds its add form, leaves one copy. S20-20 rewrites this sheet's save and is the next PR to touch it.
