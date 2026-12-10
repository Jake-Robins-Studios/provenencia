# Citation composer follow-ups

**Status:** idea, not scheduled. Spike 19 removed the New observation dialog and the observations column, which made this file's other notes moot, and took the composer's scroll positions ([map](../deployment-plan/spike-19/deployment-plan.md#where-the-notes-went)). Field hints from transcription are under [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md). Depiction page-change confirm is under [`depictions-and-likenesses.md`](depictions-and-likenesses.md).

## A citation preview beside each metadata board

Parked from Spike 15 (S15-65, descoped 2026-11-22: "skip the previews for now"). The Artifact sheet, the graph form and the composer would show the full citation their owner's values give, re-rendered as the draft changes, so a researcher sees how an inherited or overridden value prints.

**Shape:** one render request (`RenderCitationPreview`) whose `sourcemetadata.CitationValues` takes the unsaved draft's rows at the owner's level; no second resolver. One render per pause in typing. The Source page's own preview was refused 2026-11-13; reopening this idea should ask about it again. Brief S15-D34 was never written.

## The composer's strings, read by the cards

Raised in Spike 19's map review (K-11, 2026-12-10). `L10n.CitationComposer` holds strings the graph now reads: `EvidenceGraphCitationsControl`, `EvidenceGraphArtifacts`, `ObservationEntryRefusal`, `ObservationValueInput`, `BridgeKindDescriptor` and `ConnectRefusalCopy`. Once the composer is a page of the graph (S19-28), the keys the cards and the Citations control read belong in an Evidence graph namespace. A PR that touches those strings moves its own keys; a whole-namespace move is one mechanical PR when it is worth it.
