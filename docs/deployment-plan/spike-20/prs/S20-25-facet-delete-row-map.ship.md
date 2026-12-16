# Ship log — S20-25 An audited row is recorded from the stored row

**Plan:** [`S20-25-facet-delete-row-map.md`](S20-25-facet-delete-row-map.md) · **Branch:** `s20-25-stored-row-audit` · **PR:** —
**State:** stopped — re-planned (2026-12-16); the loop restarts at round 0 on the new plan

## Round 0 — implement
Head `66a5588da` (local, not pushed; branch renamed `s20-25-round0-row-maps`, kept until S20-25 lands: T-1 takes its test cases from `4c9a53f04`). Lint FAIL: `go-vet` import cycle in test only.
Steps 1–9 committed. T-1 `TestFacetDeleteMatchesCreate` 17/17 PASS; AC-1.2 shown failing with `body` dropped, then reverted.

**Stopped on:** STEP-7 adds `deleteimpact/register.go` → `sourcecredibility` (D-2, D-4 put `Columns`/`Scan` there). `core/database/sourcecredibility/assessments_test.go` is an internal test (`package sourcecredibility`) that imports `sources`, and `sources` imports `deleteimpact`. That makes an import cycle in the test build only. Non-test builds do not have the cycle. The orchestrator confirmed it with `go vet`.
Options: (a) move the test to `package sourcecredibility_test`. It uses no unexported symbol and needs about 28 prefix edits. (b) move the assessment row into a leaf package, which departs from D-2.
Deviations reported: the T-1 `subject_type_properties` case uses a provenencia-origin type because `subjecttypes.UpsertTx` refuses user origin. Some read SQL moved from `const` to `var` because `Columns()` is a function. `layoutUpdated` returns nil when nothing changed.

**User, 2026-12-16:** asked whether the cycle points to an architecture problem rather than a test-package move. Orchestrator finding: the cycle comes from `deleteimpact` being a generic engine below the writers that now needs each writer's per-table row map. Every `AuditFields` is a mechanical copy of every column: BLOB→`UUIDJSON`, nullable TEXT→`NullString`, 0/1 INTEGER→bool. T-1 already asserts that the keys equal `pragma_table_info`. The proposal is one schema-driven stored-row encoder for create and delete, with no per-table row maps or leaf packages. The user chose a re-plan. The new plan (one `storedrow` function; claims, handles, `date_values`, `depiction_values` and `optionalPointer` included at the user's word) went through review rounds 3–4.

## Cost
Plan: 4,430 words for the first plan; 4,369 for the re-plan (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 238k |
