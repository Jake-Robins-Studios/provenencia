# Ship log — S20-25 An audited row is recorded from the stored row

**Plan:** [`S20-25-facet-delete-row-map.md`](S20-25-facet-delete-row-map.md) · **Branch:** `s20-25-stored-row-audit` · **PR:** #1294
**State:** ready

## Round 0 — implement (first plan)
Head `66a5588da` (local, not pushed; branch renamed `s20-25-round0-row-maps`, kept until S20-25 lands: T-1 takes its test cases from `4c9a53f04`). Lint FAIL: `go-vet` import cycle in test only.
Steps 1–9 committed. T-1 `TestFacetDeleteMatchesCreate` 17/17 PASS; AC-1.2 shown failing with `body` dropped, then reverted.

**Stopped on:** STEP-7 adds `deleteimpact/register.go` → `sourcecredibility` (D-2, D-4 put `Columns`/`Scan` there). `core/database/sourcecredibility/assessments_test.go` is an internal test (`package sourcecredibility`) that imports `sources`, and `sources` imports `deleteimpact`. That makes an import cycle in the test build only. Non-test builds do not have the cycle. The orchestrator confirmed it with `go vet`.
Options: (a) move the test to `package sourcecredibility_test`. It uses no unexported symbol and needs about 28 prefix edits. (b) move the assessment row into a leaf package, which departs from D-2.
Deviations reported: the T-1 `subject_type_properties` case uses a provenencia-origin type because `subjecttypes.UpsertTx` refuses user origin. Some read SQL moved from `const` to `var` because `Columns()` is a function. `layoutUpdated` returns nil when nothing changed.

**User, 2026-12-16:** asked whether the cycle points to an architecture problem rather than a test-package move. Orchestrator finding: the cycle comes from `deleteimpact` being a generic engine below the writers that now needs each writer's per-table row map. Every `AuditFields` is a mechanical copy of every column: BLOB→`UUIDJSON`, nullable TEXT→`NullString`, 0/1 INTEGER→bool. T-1 already asserts that the keys equal `pragma_table_info`. The proposal is one schema-driven stored-row encoder for create and delete, with no per-table row maps or leaf packages. The user chose a re-plan. The new plan (one `storedrow` function; claims, handles, `date_values`, `depiction_values` and `optionalPointer` included at the user's word) went through review rounds 3–4.

## Round 0 — implement (re-plan)
Head `bb43bd26c`, branch cut from `plan-s20-25-stored-row` (docs PR #1293). Lint PASS. T-1 22/22.
Deviations reported:
- Dead code removed beyond the plan's Deletes: `observations` `listNotesTx`, `observationNote`, `sqlListNotesByObservation`; `subjectvocab` `bindingEntity`.
- New private helpers: `sourcemetadata` `updateLayoutRow`, `subjectvocab` `bindingRow` and `setBindingOrder`, `canonicalentities` `updateEntity`.
- Typed no-op checks are kept before every update, as D-12 does for dates.
- `effects.IDColumnOf` reads a map filled in `init`, which avoids an initialization cycle.
- `add-date-value` and `add-depiction-value` now name `storedrow`.

## Round 1 — review
Gate (beside review): FAIL go-test, go-verify → GATE-1. Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes). Base `9ba9fc7d6` (plan branch tip) … head `bb43bd26c`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `audit` `TestResolversCoverEveryEntityType`: "found only 4 entity types; parser walk broken?" | Fix now → F-1 | gate output; the test reads `EntityType:` literals and `rowFacet`'s old 4th argument, both gone |
| MNT-1 | MNT | major | Read–write–re-read–`Updated` written out at 12 sites, with 3 private helpers that take the write differently | Fix now → F-2 | verified: `rg 'storedrow\.Updated\('` lists 12 sites; same-pass cleanup of a mechanism this PR adds |
| MNT-2 | MNT | minor | `datevalues.PutTx` no-op check is `reflect.DeepEqual` over `datevalue.Value` | Rejected | A field outside the stored columns would cause one no-op `UPDATE` whose recorded change is nil (D-7). The record stays right. A stored-field list would bring back the column copy this PR removes |
| CON-1 | CON | minor | `add-catalog-delete` :106 says every audited table records through `storedrow` | Fix now → F-3 | verified: `subjects`, `properties`, `subjecttypes`, `sourcecredibilitygrades` still hand-map (plan Out) |
| CON-2 | CON | minor | `storedrow` tests not table-driven; D-9's missing-id branch untested | Fix now → F-4 | `go-tests.mdc`; branch reachable only by a misdeclaration: Landed note |

SEC+PRF: no findings (every `where` constant, every value bound; new reads are key lookups growing with rows written).

Nits (logged): `MNT-3 · storedrow.go:79 · build the Bools set once per Read` · `MNT-4 · effects/registry.go:663 · rewrap metadataEffects comment` · `CON-3 · facets.go optionalPointer · rowid order instead of id order; one Landed-note line`

### Fix plan 1

**F-1 — The entity-type coverage test reads the change builders' entity arguments** (from GATE-1)
Files: `core/database/audit/scopes_internal_test.go`.
Failing test first: `scripts/test.sh go ./core/database/audit -run TestResolversCoverEveryEntityType` fails with "found only 4 entity types; parser walk broken?" (go-test and go-verify).
Do: keep the `EntityType:` literal walk. Replace the dead `rowFacet` branch with the first string-literal argument of calls to `rowchange.Created`, `rowchange.Updated` and `rowchange.Deleted` (selector `rowchange.<Name>`), which the remaining hand-built writers use. Then add every entity in `effects`' table registry that `storedrow` reads through. Those come from `effects` by construction, so the test only checks that `effects.AuditedTable` accepts them. Rewrite the doc comment to say so. Keep the `< 10` floor.
Check: the test passes in plain and `--verify`; scripts/lint.sh PASS.

**F-2 — One `storedrow` entry point per write kind** (from MNT-1)
Files: `core/database/storedrow/storedrow.go`, `storedrow_test.go`, every production caller of `storedrow.One` + `Created`/`Deleted`/`Updated` (`rg -n 'storedrow\.(One|Updated)\(' core --glob '!*_test.go'`), `.agents/skills/add-catalog-delete/SKILL.md`.
Do: add `func Create(q database.Querier, table, where string, args []any, write func() error) (rowchange.Change, error)` (runs `write`, then `One`, returns `Created()`). Add `func Update(q database.Querier, table, where string, args []any, write func() error, keep ...string) (*rowchange.Change, error)` (`One`, `write`, `One`, `Updated`). Add `func Delete(q database.Querier, table, where string, args []any, write func() error) (rowchange.Change, error)` (`One`, `write`, `Deleted()`). Move every writer site onto them. A create whose row is finished by a second statement (a ref set after the insert) does both statements in its `write`. Typed no-op checks stay in the writers, before the call. Delete `sourcemetadata` `updateLayoutRow`, `canonicalentities` `updateEntity`, and the read/re-read in `subjectvocab` `setBindingOrder`. `rowFacet`, `optionalPointer`'s many-row read and `releaseRow` keep `Read`/`One`. Add a T-2 case for each new function. The skill names `Create`, `Update`, `Delete` in place of "`One` then …". Build the `Bools` set once per `Read` (MNT-3).
Check: `rg -n 'storedrow\.Updated\(' core --glob '!*_test.go'` prints only `storedrow.go`; `rg -n 'func updateLayoutRow|func updateEntity' core` prints nothing; `scripts/test.sh go` passes for every changed package; scripts/lint.sh PASS.

**F-3 — The delete skill names the tables `storedrow` covers** (from CON-1)
Files: `.agents/skills/add-catalog-delete/SKILL.md` (:106).
Do: limit the sentence to the tables this PR moved, in the map working rule's words (`deployment-plan.md` rule "A delete's change and its create's change come from one function"): every table `deleteimpact` removes or updates, plus the owned `date_values` and `depiction_values`; a new audited table records through `storedrow` too.
Check: scripts/lint.sh PASS.

**F-4 — `storedrow` tests are table-driven** (from CON-2, CON-3)
Files: `core/database/storedrow/storedrow_test.go`, the plan's Landed note.
Do: one table of named cases for `Read`/`One` (`citation_bool_and_null`, `binding_int_and_property_id`, `layout_rowid_order`, `unknown_table`, `no_entity`, `none`, `two`), one for `Updated` (`equal_rows`, `sort_order_with_keep`, `only_keep_key_changed`), and F-2's three functions as cases. Landed note: D-9's missing-id-column error is reachable only by a wrong `IDColumn`; `optionalPointer` now reads in rowid order.
Check: `scripts/test.sh go ./core/database/storedrow -v` names each case; scripts/lint.sh PASS.

## Round 1 — fix
Head `8c35fc07d`. Lint PASS. F-1 to F-4 done. Deviations:
- F-2 added `Create`, `Update` and `Delete`; `Read` builds its `Bools` set once.
- An insert that can write nothing returns a private sentinel from `write`: `errAlreadyBound`, `errNoLayoutWrite`.
- `optionalPointer` runs `Update` on each row `Read` finds (one more read per row).
- `bindingRow` was deleted.
- The two value creates kept `One` + `Created`, because their ids are minted inside the insert.
- F-1 failing-first was not re-run locally; the gate output is its evidence.

GATE-1 (test-only): read by the orchestrator, **Resolved**. CON-1 (F-3): read, **Resolved**. CON-2 (F-4): read, **Resolved**.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (round 1 had a Fix-now major). Scope `ad3d5e3d9...8c35fc07d`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 (r2) | MNT | major | Not resolved: `datevalues.PutTx` and `observations` `resolveDepiction` still write, `One`, `Created` by hand | Fix now → F-5 | verified: `rg '\.Created\(\)'` prints `storedrow.go`, `depiction.go:81`, `datevalues.go:165`. Small, agreed (F-2's own scope), reversible |

### Fix plan 2

**F-5 — The two value creates go through `storedrow.Create`** (from MNT-1 round 2)
Files: `core/database/datevalues/datevalues.go` (`insert` :58, `PutTx` :156), `core/database/depictionvalues/depictionvalues.go` (`InsertTx` :25), `core/database/observations/depiction.go` (`resolveDepiction` :73).
Do: the caller mints the id (`uuid.NewV7`, as `insert` and `InsertTx` do today) and passes it in. `insert(q, id, v)` and `InsertTx(tx, id, v)` take it, and the one caller of each wraps the insert in `storedrow.Create(tx, "<table>", "id = ?", []any{id}, …)`. No other caller exists (`rg -n 'depictionvalues.InsertTx' core` prints only `depiction.go`).
Check: `rg -n '\.Created\(\)|\.Deleted\(\)' core --glob '!*_test.go'` prints only `storedrow.go`, `deleteimpact/facets.go`, `deleteimpact/handle_gone.go`, `deleteimpact/register.go` and `observations` `replaceNotes`; `scripts/test.sh go ./core/database/datevalues ./core/database/depictionvalues ./core/database/observations ./core/database/sources ./core/database/deleteimpact` passes; scripts/lint.sh PASS.

## Round 2 — fix
Head `6a7bcec26`. Lint PASS. F-5 done; `add-depiction-value` :38 updated for the new `InsertTx(tx, id, v)` signature. MNT-1 **Resolved**: `.Created()`/`.Deleted()` now appear only in `storedrow.go` and the `deleteimpact` and `replaceNotes` release paths.

## Result
Merged `origin/main` (`319ee8bf3`). Full gate PASS (perf included). Open: none · follow-ups: none · to user: — (both plan-review To user items were answered before the build).

## Cost
Plan: 4,430 words for the first plan; 4,369 for the re-plan (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 238k |
| 0 (re-plan) | implementer | sonnet | 262k |
| 1 | CON | opus | 146k |
| 1 | MNT | opus | 114k |
| 1 | SEC+PRF | opus | 93k |
| 1 | implementer | sonnet | 139k |
| 2 | MNT | opus | 53k |
| 2 | implementer | sonnet | 79k |
