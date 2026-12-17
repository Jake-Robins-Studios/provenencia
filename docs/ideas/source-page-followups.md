# Source page follow-ups

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. How the Source page learns that its Source is gone.

## Missing-Source errors outside the page context

A Source deleted elsewhere reaches the Source page as `sources.not_found` through `SourcePageContext.fail` from the sections that write through the page context. The note, metadata, credibility and Artifact packages, and `SourceCopyModel` and `SourceGraphFormModel`, still map a missing Source in their own Go package or Swift model; give each the same `sources.ErrNotFound` and route the two form models through `fail` when those files are next touched. S15-32 left `SourceCopyModel` as it was: it has two hosts and the Sources list has no `SourcePageContext`. (S15-03 plan)

## Delete after the Source was deleted elsewhere

Delete from the Source page after the Source was deleted in another window: `DeleteImpactFlow` reports `sources.not_found` as its own error, not through `SourcePageContext.fail`, so the page does not leave with the "was deleted" notice. Route it through `fail` when `DeleteImpactFlow` is next touched. (S15-03 plan)

## A far Sources position opens at the top

The Sources table reports a document shorter than its rows until they are drawn, so a far position opens at the top on Back (S16-72; accepted by the user to try in practice, 2026-11-25). One way out is left: keep the page alive while another place is shown. Giving the table its row heights (an AppKit table for exact heights, or a height estimate) was dropped by the user, 2026-11-25.

## The Add and Copy sheets flag an empty needed date

The Source page header flags an undated Source whose type's citations need the date (S15-42), but the Add and Copy Source sheets' date field does not: neither sheet reads the date's requirement. `GetDraftMetadataBoardResponse.date_requirement` already answers it for a type at level `source`; the Copy sheet reads that board from S16-75, the Add sheet reads none. A sheet that reads it on open and on a type change draws `CatalogCitationRequirement.markKind(hasValue:)`'s dot before the field, as the header does. Left out of S15-42 (user, 2026-11-30).

## The Sources list and Person page read a marked date as printed

After S15-42 the Source page header reads a marked date as the citation prints it ("n.d.", "[12 March 1880]"), while the Sources list and the Person page's Sources section still read an unknown date "Undated" and a supplied one without brackets (`PVPublishedDate`, `SourceDateText.line`). Every Source read already carries `Source.date_display_text`, so the rows can draw `SourceDateText.shown`. Left out of S15-42 (S15-42 review, 2026-11-30).

## The Copy sheet's board stops

Four models copy the board's pre-save guard (`unconfirmedInputMessage` → error, scroll to top, return): `ArtifactSheetModel.save`, `SourceGraphFormModel`, `CitationComposerModel.saveCitation` and `SourceCopyModel.copy()`; only the Copy sheet puts the stop under the save-failure prefix (`copySourceSaveErrorMessage`). One shared board guard would fix it for all. The Copy sheet's type-change re-read also dims the board (`SourceCopyDialog`, `.disabled(model.isReadingBoard …)`) with nothing for VoiceOver.

## A credibility save with no grades says nothing

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L17), parked 2026-12-07. Save returns without a word (`SourceCredibilitySection.save`, `.kept(error: nil)`) when no grade resolves: the draft's key matches none and the grade list is empty, as when it has not loaded. A chosen or default grade never reaches it. Either disable Save until the grades are loaded, or say what is missing. It is small; pull it in when the section is next touched.

The audit's other silent action, a note delete during an add, ships in Spike 20's S20-10 with the draft refusal `PVInlineDraft` gains.
