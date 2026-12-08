# Ship log — S20-03 A damaged File row never hides a page

**Plan:** [`S20-03-damaged-file-row.md`](S20-03-damaged-file-row.md) · **Branch:** `s20-03-damaged-file-row` · **PR:** #1212
**State:** ready

## Round 0 — implement
Head `ee7963c28`. Lint PASS. Report: no deviations from Decisions or Scope. Test-only differences (recorded in the plan's Landed note): T-6's AC-1.5 row is a subtest of `TestSetCoverMakesThumbnailFirst`; new helpers `damagedThumbnail` and `assertNoAuditAction`; `TestArtifactAttachFile` sets up its own project; `add-audit-scope` unchanged (sweep found nothing).

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `assertAuditActionPresent` left with no callers; `assertNoAuditAction` copies its body; `core/ingest/file_test.go` `auditCount` is a third copy | Fix now → F-1 (same-pass cleanup) | verified: `git grep` finds only the definition; both bodies run the same `SELECT COUNT(*) … action_type = ?` |
| CON-1 | CON | minor | No handler test that attaching to a missing Artifact returns `ErrInvalid` and leaves no File, object or temp | Fix now → F-2 | verified: no `IngestArtifactFile` test sends an unknown `ArtifactId`; D-10 changed this path |
| MNT-2 | MNT | minor | Three damage statements pasted as literals in eight places across the handler tests | Fix now → F-3 (same-pass cleanup) | `rg not-a-checksum` 8 hits, all in files this PR adds to |
| MNT-4 | MNT | nit | `AttachFile` diffs unchanged `label`/`description` and has an unreachable `change == nil` branch | Fix now → F-4 (small, agreed) | verified `artifacts.go:235-241`: `prev.FileID` is empty there, `fileID` is 16 bytes |
| MNT-3 | MNT | nit | `damagedThumbnail` damages nothing; reads the path before damage | Fix now → F-4 (small, agreed) | name only |
| CON-2 | CON | nit | D-11 names `writes.Run`; `ingest/file.go:167` uses `writes.Call` | Fix now → F-4 (Landed note line) | `Call` wraps `Run`; same behavior, note the shape |
| CON-3 | CON | nit | PR body "Deviations: None" contradicts the Landed note | Orchestrator, step 8 PR body | — |

Nits (logged): `MNT-5 · artifacts_test.go:146, ingest/file_test.go:130 · reuse_file absence asserts guard a removed name`

### Fix plan 1

**F-1 — One audit-count probe, built on `dbtest.Count`** (from MNT-1)
Files: `api/ffi/handlers/harness_test.go`, `api/ffi/handlers/artifacts_test.go`, `core/ingest/file_test.go`.
Do: delete `assertAuditActionPresent`. Rewrite `assertNoAuditAction` to read the count through `dbtest.Count(t, dbtest.MustDB(t, c), "SELECT COUNT(*) FROM audit_transactions WHERE action_type = ?", action)` inside its `catalogsession.Do` (the shape `core/onboarding/complete_test.go:124` uses). Replace the `auditCount` closure in `core/ingest/file_test.go` with direct `dbtest.Count` calls (or a one-line closure over it).
Check: `grep -rn "FROM audit_transactions WHERE action_type = ?" --include=*_test.go .` prints only `dbtest.Count` call sites (no `.Scan(&n)` copy); `git grep -n assertAuditActionPresent -- '*.go'` prints nothing; scripts/lint.sh PASS; `scripts/test.sh go ./api/ffi/handlers ./core/ingest` ok.

**F-2 — Handler test: attach to a missing Artifact** (from CON-1)
Files: `api/ffi/handlers/artifacts_test.go`.
Failing test first: not applicable (pins existing behavior from D-10); write it, confirm it passes.
Do: beside the subtest "an Artifact that has a File refuses and leaves nothing", add one that sends `IngestArtifactFile` with a fresh `files.NewID()` as `ArtifactId`. Expect `errors.Is(err, artifacts.ErrInvalid)` (or the mapped FFI error the handler returns for it — assert what the sibling subtest asserts for its refusal), the same `objectRelPaths` as before the call, no `.ingest-` temp, and 0 `files` rows. Reuse the sibling subtest's helpers.
Check: the new subtest passes; scripts/lint.sh PASS.

**F-3 — Name the three damage statements once** (from MNT-2)
Files: `api/ffi/handlers/harness_test.go`, `artifacts_test.go`, `cover_test.go`, `sources_test.go`, `search_catalog_test.go`.
Do: next to `damageCatalog` in `harness_test.go`, declare three named constants for "the Artifact's File checksum does not parse", "the derived File's checksum does not parse" and "the Artifact's File row is deleted", and use them at every copy.
Check: `rg -n "not-a-checksum" api/ffi/handlers` prints only the two constant declarations; `rg -n "DELETE FROM files WHERE id IN \(SELECT file_id FROM artifacts\)" api/ffi/handlers` prints only its declaration; `scripts/test.sh go ./api/ffi/handlers` ok.

**F-4 — Small tidy-ups** (from MNT-4, MNT-3, CON-2)
Files: `core/database/artifacts/artifacts.go`, `api/ffi/handlers/sources_test.go`, the plan's Landed note.
Do: in `AttachFile`, diff only `file_id` in `rowchange.Updated` and drop the unreachable `change == nil` branch (keep the guard only if `rowchange.Updated` can return nil for differing `file_id` — it cannot; return `[]rowchange.Change{*change}`). Rename `damagedThumbnail` to `thumbnailBeforeDamage`. Add one line to the plan's Landed note: `CreateFile` uses `writes.Call`, which wraps `writes.Run` (D-11) and drops the revision it does not need.
Check: `TestArtifactAttachFile` and `TestEveryAuditedWriteReturnsEffects` pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `933619a66`. Lint PASS. F-1 to F-4 done. Deviations: F-3 left the `type off the allowlist` statement in `search_catalog_test.go` (not one of the three named); F-1 to F-4 in one commit (`e063f0eaa`), which lacks the Co-Authored-By trailer and was pushed unamended.
CON-1 → **Resolved** (orchestrator read: subtest "a missing Artifact refuses and leaves nothing" asserts `ErrInvalid`, unchanged objects, no temps, 0 `files` rows). MNT-4, MNT-3, CON-2 → **Resolved** (read the diff and the Landed note).

## Round 2 — review
Gate (beside review): PASS (no perf). Reviewers: MNT (MNT-1 was a Fix-now major).
MNT-1 → **Resolved** (one audit-count probe on `dbtest.Count`; dead helper deleted). No new findings. No Fix plan 2.

## Result
Gate PASS (full, with perf) at `933619a66` (`origin/main` unchanged since the branch was cut; a first full run refused go-perf because the Mac was busy, load 10.4 — re-run when idle, not a test failure) · open: none · follow-ups: none · to user: — Scope `ee7963c28...933619a66`.

## Cost
Plan: 4,786 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 206k |
| 1 | CON | opus | 113k |
| 1 | MNT | opus | 81k |
| 1 | SEC+PRF | opus | 69k |
| 1 | implementer | sonnet | 87k |
| 2 | MNT | opus | 39k |
