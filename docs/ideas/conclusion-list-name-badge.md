# Drop the +N badges from Conclusion lists

**Status:** idea only, not roadmapped (user, 2026-12-06). Small, Swift only.

## The problem

Conclusion list rows carry two `+1` / `+2` badges:

- **Title +N** on Places and Organizations rows: how many other kept names the record has past the one shown.
- **Place +N** on People rows (the birth and death line) and Events rows (the date and place line): how many places are still competing after the place vote. Places on one chain fold into one; places on different chains stay competing ("York" against "Leeds").

Neither number says what it means, and neither adds anything a researcher acts on. A list is not the place to work through reconciliation.

## The change

A list row shows what the reconciler chose (the title, the first place) and nothing about the rest. A researcher who wants more opens the detail page, which already shows other names and marks competing places as mixed.

### Title +N

- `ConclusionListPage` stops passing `extraCount:` to `PVTitleText`; drop `extraCount` from `ConclusionListKind` and its default, and from `PlacesListView` and `OrganizationsListView`.
- Drop the "N more names" part of `L10n.Workspace.placeRowAccessibility` and `organizationRowAccessibility`.
- Delete what that leaves dead: `KeptNames.extraCount`, `CatalogPlaceSummary.extraNameCount`, and `PVTitleText`'s `extraCount` parameter.

### Place +N

- `PersonsListView` draws `PVDatePlaceLine(line, …)` without `showsExtraPlaces`; `EventsListView`'s `EventSecondaryLine` stops passing `extraCount:`.
- Drop the "N more places" part of both rows' accessibility labels (`PersonsListView.accessibilityLabel`, `EventsListView.placeTail`); delete `L10n.Conclusions.morePlaces` if nothing else reads it.
- Delete what that leaves dead: `showsExtraPlaces`, `PersonLifeDisplay.LifeLine.extraPlaces`, `EventSecondaryDisplay.Content.extraPlaces`, and `PVDatePlaceLine`'s `extraCount` parameter.
- **Keep `DerivedPlace.extra`.** `PersonDetailContent` and `EventDetailContent` read it to mark a place row as mixed.

### Both

- Remove the `extraCount:` uses in the `PVList` preview, and the strings that go from `Localizable.xcstrings`.
- Keep `PVBadge.moreCount`: `SourcePageArtifactRow` still uses it.
- Update the Swift tests that check the counts or the accessibility text (`PersonsListTests`, `PersonDetailTests`, `PersonLifeDisplayTests`, `PersonTimelineContentTests`; `DerivedPlaceTests` stays).
