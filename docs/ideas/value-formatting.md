# Value formatting

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. Date and number text is built in more than one place, and some value formatting sits in `Features/` instead of `Platform/`.

## Two date formatters

`DateRowDisplay` and `DateValueDisplay` are two date formatters; unify them behind one style and precision. (A-37, S13-34)

## The date draft carries editor flags

`DateValueDraft` still carries one editor flag, `showAdvanced`, set from the input and toggled by the editor, so the draft is not pure formatting input; move it into the editor's own state. The two time flags it once carried are gone. (A-36, S13-34)

## Integer text differs between two displays

Integer text differs between `ReconciledValueDisplay` (grouping never, locale) and `ObservationValueDisplay`; unify them behind one formatter. (S14-36 review M-5)

## The Timeline reads the Events list's formatting

The Timeline reads `EventsList.spokenLine` and `EventsList.location` from `Features/Conclusions/EventsListView.swift`; move the two to `Platform/`, beside `ConclusionSummaryDisplay` and `EventSecondaryDisplay`, which already moved. (P-26, Person page audit)

## A Platform formatter imports SwiftUI

`macos/App/Platform/PersonLifeDisplay.swift` imports SwiftUI, though a Platform formatter needs Foundation only.
