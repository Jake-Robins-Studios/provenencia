# Review — S18-29 Skills name the audited write path

**Verdict:** Fits with changes — Ready with changes (round 1: Reshape — Ready with changes)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1 (Reshape): one read helper in `core/database` instead of a checked `beginRead` kind in the guard list, in this PR or a preparatory PR. Recommended: this PR. **Answered** (user, 2026-12-05): the helper in S18-29.

## Writer's own calls

- `Catalog.Read` takes `func(*sql.Tx) error` and the caller captures its results, not a generic `Read[T]`: `ListCitationWorkspaces` returns two values.
- `deleteimpact.Snapshot` takes the catalog instead of a `*sql.DB`, so it can use `Read`.
- `datevalues.Lookup` and `namevalues.Lookup` stay (the rest of L39 was dropped); the skills no longer name them.
- `TestBeginOnlyInDatabaseAndWrites` keeps its name: the working rule names it.
- `date-values.mdc`, `seeded-vocabulary.md` and the quick lens example are corrected beyond the map row's file list.
- Version bump: none.
- Each moved read keeps its body in an unexported `…Tx` function behind a wrapper that returns zero values on an error; `GetFormats` now checks its id before the catalog is opened (`ErrInvalid` before `ErrClosed`).
- `Catalog.Read` keeps its name although `effects.Read` names the cache-read vocabulary: one is a method on the catalog, the other a type.

## Round 1 — maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | 14 read transactions repeat the same opener; a guard list with a `Commit` check is a second mechanism beside a root helper | Fixed after the user's answer: D-3 `Catalog.Read`, STEP-2, T-3; the guard keeps `beginSetup` and `beginTestSupport` |
| M-2 | blocker | `datevalues.InsertTx` stays as an unaudited write on a bare `*sql.DB`; D-2's reason is wrong (`Canon.Members` already begins on `k.db`) | Fixed: D-2 deletes both `InsertTx`; three callers move to `PutTx`; `Canon.Date` is a test-support row |
| M-3 | major | The owner-write rule would be written three times per skill | Fixed: Guidance rows point to § Owning a DateValue and item 3 |
| M-4 | minor | Two kinds nothing checks | Fixed: a `beginTestSupport` row outside a `…test` folder fails (D-4, T-2 row 6) |
| M-5 | minor | README read list is out of `effects.Reads` order | Fixed: the Guidance row lists all eight in registry order |
| M-6 | minor | `TestInsertLookup` names a deleted function | Fixed: renamed `TestPutLookup` (D-1) |
| M-7 | nit | The guard's name | Declined: working rule (Batch 9) names `TestBeginOnlyInDatabaseAndWrites`; the doc comment carries the rule |

## Round 1 — executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | major | 33 `Insert` calls, not 35 | Fixed (§4) |
| X-2 | major | "card position" is no term the code uses | Fixed: "subject position" |
| X-3 | minor | STEP-1 check expected a hit that cannot occur | Fixed: prints nothing |
| X-4 | blocker | `beginSites` and the check function unspecified | Fixed: Codebase fit signatures; `checkBegin` is pure; keys and receiver rule in §6 |
| X-5 | major | `protoc` may be missing | Fixed: STEP-4 hand-edits the two comments and says so |
| X-6 | major | Xcode cannot run on Linux | Declined: `check-pr.sh` PASS is the repo's DoD for every PR; ship-pr runs it on macOS |
| X-7 | minor | `putNew` error handling and return | Fixed: D-1 |
| X-8 | minor | Filter rule wording | Fixed: `path.Dir(file.Rel) == "core/database"` and the `core/writes/` prefix |
| X-9 | minor | `add-date-value` item 3 still says Tx-scoped inserts wait | Fixed: Guidance row |
| X-10 | minor | `seeded-vocabulary.md`, the quick lens | Fixed: Guidance rows, sweep, D-8 |
| X-11 | minor | Risk row overstated `check-guidance-names.py` | Fixed |
| X-12 | nit | Lookup wording | Fixed: Out row says the skills do not name them |

## Round 2 — maintainability

Round-1 answers checked against the code: M-1 to M-6 hold; the M-7 decline holds.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-8 | blocker | `add-catalog-query:54` and `core/writes/README.md:15` would still teach `db.Begin` and the old exemption | Fixed: two Guidance rows, a §4 row, STEP-5 and its `db\.Begin` sweep |
| — | minor | `Catalog.Read` shares a word with `effects.Read` | Declined: a method on `Catalog` and a type in `effects` do not collide in use; see Writer's own calls |
| — | minor | "10 rows" against an 11-row table | Fixed: Edges says 10 at the base plus `Canon.Date` |

## Round 2 — executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| F-1 | major | No convention for captured results inside `func(tx) error` | Fixed: §6 Go core gives the wrapper and the `…Tx` body rule, with `RenderPreview` worked |
| F-2 | major | A captured result could leak a partial value on error | Fixed: the wrapper returns zero values on an error |
| F-3 | minor | `GetFormats` check order | Fixed: the change is stated and accepted |
| F-4 | minor | `Snapshot` nil guard | Fixed: kept |
| F-5 | minor | T-3 package and setup | Fixed: package `database`, `Create` as `TestCreateOpen` does |
| F-6 | minor | `namevalues.go` package comment names `UpdateTx` | Fixed: Guidance row and sweep |
| F-7 | nit | Counts and "§3 item 2" | Fixed |

## Cost

Plan 4,042 words at round 1, 5,080 after round 2 (+26%): the growth is the read helper the user chose (D-3, STEP-2, T-3, the reads list and its wrapper rule) and the guidance it makes stale; inside the 5,500-word warning line.
