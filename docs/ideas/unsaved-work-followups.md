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
