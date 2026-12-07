# VoiceOver follow-ups

**Status:** idea only, not on the roadmap. What VoiceOver says that a sighted reader would not be told, found after Spike 18's kit work (errors spoken by default, the highlighted option spoken).

## A research label is read as if it were a name

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L7), parked 2026-12-07. A record with no name shows its research label in italic, so a sighted reader sees it is the researcher's working label and not a name from the evidence. VoiceOver reads the same words with nothing to mark them: `PVTitleText.spokenText` (`PVTitleText.swift:18`) returns the label as it would a name. S17-D12 decided this on purpose (TS-4: the label is spoken plain), so this is a question to reopen, not a bug.

Options: say "research label" after the words, as a trait or a hint; or say it only where a title stands alone (a page header, a list row) and not inside a sentence.

Related: [keyboard regions](../deployment-plan/spike-19/keyboard-regions.md), taken into Spike 19, for the keyboard side.
