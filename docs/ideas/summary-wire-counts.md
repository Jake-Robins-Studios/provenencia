# Conclusion summary counts no view reads

**Status:** idea only, not roadmapped. Parked 2026-12-11 from S20-30's plan review (it drops the Conclusion lists' +N badges, the counts' stated purpose).

## The problem

Go computes four counts on every Conclusion summary and sends them over the wire, and no Swift view reads them:

- `PersonSummary.name_value_count`, `EventSummary.event_name_count` and `event_type_count` in `api/proto/engine.proto`, each documented as "the list's +N", and `EventSubject.name_value_count`.
- Computed in `core/database/conclusionsummaries` (`compose.go`; `NameValueCount`, "the extras as +N"), sent by `api/ffi/handlers/conclusion_summaries.go`, decoded into `CatalogPersonSummary.nameValueCount` and `CatalogEventSummary.eventNameCount` / `eventTypeCount` (`GoStore.swift`, `GenealogyStore.swift`), read only by preview data and tests.

## The change

Reserve the four proto fields, drop the Go counts and their test asserts, and drop the Swift fields, or give each count a reader that needs it. One PR across proto, Go and Swift; no chrome change.
