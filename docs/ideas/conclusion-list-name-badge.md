# Drop the +N name badge from Conclusion lists

**Status:** idea only, not roadmapped (user, 2026-12-06). Small, Swift only.

## The problem

Places and Organizations list rows show a `+1` / `+2` badge beside the title: how many other kept names the record has past the one shown. It is unclear what the number means, and it adds nothing a researcher acts on. A list is not the place to work through how names reconcile.

## The change

A list row shows the title the reconciler chose, and nothing about other names. A researcher who wants the other names opens the detail page, which already shows them.

- `ConclusionListPage` stops passing `extraCount:` to `PVTitleText`; drop `extraCount` from `ConclusionListKind` and its default, and from `PlacesListView` and `OrganizationsListView`.
- Drop the "N more names" part of `L10n.Workspace.placeRowAccessibility` and `organizationRowAccessibility` (and their `Localizable.xcstrings` entries), so VoiceOver matches the screen.
- Delete what that leaves dead: `KeptNames.extraCount`, `CatalogPlaceSummary.extraNameCount`, and `PVTitleText`'s `extraCount` parameter (its only other use is the `PVList` preview). Keep `PVBadge.moreCount`: `PVDatePlaceLine` and `SourcePageArtifactRow` still use it.
- Update the Swift tests that check the count or the accessibility text.

## Open question

The Events list and the People list's life line carry a separate `+N` after the place (`extraPlaces`, more places than the one shown). It is not about names, so this idea leaves it. Decide whether it goes the same way.
