# S20-44 — Promoted means every card is promoted

**Status:** Planned
**Spike / slice:** Spike 20 · Batch 23 — Promoted means every card is promoted
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the badge, the filter and the graph card draw as they do; only when Promoted is shown changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-44-promoted-every-card`
**Version bump:** minor — an additive proto field old clients ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md) (a translator comment only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** working rule "(Batch 23) A graph is Promoted when every card Promote can file is filed"; the map's [S20-44 scope entry](../deployment-plan.md#s20-44--promoted-means-every-card-is-promoted); [`promote-graph-alignment.md`](../../../promote-graph-alignment.md) (a bridge has no claim of its own; Skip leaves a row unpromoted)
**Planned:** 2026-12-17 against `main` @ `f42b64d`
**Review:** [`S20-44-promoted-every-card.review.md`](S20-44-promoted-every-card.review.md) — Fits with changes / Ready with changes, 1 round

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

On the Sources list, an Evidence graph reads **Promoted** only once every person, event, place and organization card on it is promoted. A graph with ten such cards, nine promoted and one left on **Skip** on the Promote page, reads **In progress** in the Status column, under the status filter, on the Source's badge and on the Source page's graph card. Today it reads Promoted as soon as one card is.

**Why now.** The user's call, 2026-12-17 (Batch 23): Promoted should mean the graph's work is done.

**What stays.** The three statuses, their words, badges and icons; Not started; the "N subjects · N observations" line; how a Source's status rolls up its graphs (`EvidenceStatus.aggregate`); what Skip writes.

## 2. User stories

**US-1.** As a researcher, when I leave a card skipped on the Promote page, the Sources list keeps the graph In progress so that I can find the graphs with work left.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A graph with 10 person/event/place/organization cards, 9 with an accepted claim, 1 skipped | Graph status In progress; its Source (only graph) In progress; the Source is listed under the In progress filter, not Promoted |
| AC-1.2 | The same graph after the tenth card is promoted | Promoted |
| AC-1.3 | A graph with 2 persons, both promoted, and a relationship card between them (unfiled bridge) | Promoted: the bridge card does not hold it back |
| AC-1.4 | A graph whose only cards are bridges (a participation card alone) | In progress |
| AC-1.5 | A graph with cards, none promoted | In progress (as today) |
| AC-1.6 | A graph with no Subjects | Not started (as today) |
| AC-1.7 | A person card with only a provisional claim, beside one promoted person | In progress: provisional is not promoted (as `FiledCount` counts today) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `evidencegraphs.Progress` counts the primary-kind Subjects of a graph | STEP-1, AC-1.1, AC-1.3, AC-1.4 |
| `EvidenceGraphProgress.promotable_count` on the wire, filled by the handler | STEP-2 |
| Swift progress value carries it; `GoStore` maps it | STEP-3 |
| `SourcesGraphCounts.status` reads Promoted only when every promotable card is filed | STEP-4, AC-1.1 to AC-1.7 |
| Doc comments and the `statusPromoted` / `statusInProgress` translator comments say the new rule | STEP-5 |

| Out | Home |
| --- | --- |
| Showing "9 of 10 promoted" or any new count on screen | not planned (would need a brief) |
| Changing what the "N subjects" count includes | not planned (user, 2026-12-17: unchanged) |
| Changing what Skip writes on the Promote page | not planned |
| A Source's rollup over its graphs | not planned (`aggregate` already requires every graph Promoted) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Engine counts | `core/database/evidencegraphs/progress.go` `Progress`, `Progress.add`, `loadProgress` | `SubjectCount` counts every non-`source` Subject (bridges included); `FiledCount` counts accepted claims on `vocabkey.IsPrimaryType` Subjects. No count of primary Subjects; the `FiledCount` comment names three kinds, not four |
| Index | `core/database/evidencegraphs/index.go` `GraphIndex.Progress`, `AllProgress` | Copies `Progress` whole; no change needed |
| Wire | `api/proto/engine.proto` `EvidenceGraphProgress` | Fields 2, 3, 6, 7; 1, 4, 5 and the names `source_id`, `uncited_count`, `primary_count` reserved |
| Handler | `api/ffi/handlers/evidence_graph_progress.go` `protoProgress` | Maps four fields |
| Swift value | `macos/App/Platform/GenealogyStore.swift` `EvidenceGraphProgress` | `filedCount: Int = 0`; no promotable count |
| GoStore | `macos/App/Platform/GoStore.swift` `mapEvidenceGraphProgress` | Maps four fields |
| Status | `macos/App/Features/Sources/SourcesGraphCounts.swift` `SourcesGraphCounts.counts`, `status`, `init(progress:…)` | `filed > 0 ? .promoted : .inProgress` — the bug |
| Count line | `macos/App/Platform/L10n.swift` `L10n.Sources.graphCounts` (`.counts(subjects: 0, observations: 0, filed: 0)` and `case .counts(let subjects, let observations, _)`) | Ignores the filed count |
| Status enum | `macos/App/Features/Sources/SourcesModel.swift` `EvidenceStatus` doc comment | "promoted (at least one Subject filed by a Promote)" |
| Copy | `L10n.swift` `L10n.Sources.statusInProgress`, `statusPromoted` comments | "…: at least one subject and none promoted"; "…: graphs with at least one promoted subject" |
| Preview | `macos/App/Features/Sources/SourcesListPreviews.swift` `g1-1` | `filedCount: 2` of 5 subjects, meant as Promoted |
| Go tests | `core/database/evidencegraphs/progress_test.go` `TestFiledCounts`, the list/get case near line 235 | Assert `SubjectCount`, `FiledCount` |
| Handler test | `api/ffi/handlers/evidence_graph_progress_test.go` `TestListEvidenceGraphProgress` | Asserts `GetFiledCount() == 0` on a one-place fixture |
| Swift tests | `macos/ProvenenciaTests/SourcesModelTests.swift` `graphProgressCopyMatchesBoard`, `oneStatusPerSource`, `statusFilterMatchesTheBadge`, `filtersCombineAndClear`, `statusFilterWaitsForCounts`, helper `progress(_:subjects:filed:)`; `SourcePageModelTests.swift` (lines ~1795, ~1810); `WorkspaceSessionTests.swift` (line ~679) | Build `.counts(subjects:observations:filed:)` or `EvidenceGraphProgress(… filedCount: 1)` expecting Promoted |

**Precedent.** `FiledCount` itself: one grouped read in `loadProgress`, folded in `Progress.add`, one proto field, one Swift field with a `= 0` default, mapped in `GoStore`. Copy that shape field for field.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | "Promotable" means `vocabkey.IsPrimaryType(key, origin)`: the same test `FiledCount` and `promote.go` use | Promote refuses any other type (`promote.ErrUnsupportedType`); numerator and denominator from one rule | `filed == subjectCount` — bridges are never filed, so a graph with a relationship card never reads Promoted |
| D-2 | Engine field: Go `Progress.PromotableCount int32` *(new)*, proto `int32 promotable_count = 8` *(new)* | Field 5 and `primary_count` are reserved | Reusing 5 — breaks the reservation |
| D-3 | Counted in `Progress.add` from the existing grouped row (`n` when primary), no new query | Same read, no cost | A second query |
| D-4 | Status rule in Swift `SourcesGraphCounts.status`: `.promoted` when `promotable > 0 && filed == promotable`, else `.inProgress`; `.notStarted` unchanged | Status is computed there today; the engine sends counts, not statuses | A Go status enum on the wire — moves a Mac-only label decision into the engine |
| D-5 | `SourcesGraphCounts.counts` becomes `counts(subjects: Int, observations: Int, promotable: Int, filed: Int)`, no default | Every caller states it; a default of 0 would silently read In progress | A Bool decided in `init(progress:…)` — splits the rule from `status`, where the other two statuses are decided |
| D-6 | Swift `EvidenceGraphProgress.promotableCount: Int = 0` *(new)*, defaulted as `filedCount` is | Matches the struct's existing style; zero-filled test values stay valid | — |
| D-7 | Test helper `SourcesModelTests.progress(_:subjects:filed:)` sets `promotableCount: subjects` | Its callers model all-primary graphs | A new parameter at every call |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Progress.PromotableCount` *(new)* | field | `Progress.FiledCount` | Extends `Progress`; a new number, not a reuse |
| `EvidenceGraphProgress.promotable_count = 8` *(new)* | proto field | `filed_count = 6` | Same message, additive |
| `EvidenceGraphProgress.promotableCount` (Swift) *(new)* | field | `filedCount` | Same struct |
| `promotable:` on `SourcesGraphCounts.counts` *(new)* | enum payload | `filed:` | Same case |

**Builds on.** `vocabkey.IsPrimaryType`; the progress index and its `effects.ReadEvidenceGraphProgress` invalidation (the `subjects` and `identity_claims` entries in `core/database/effects/registry.go` already report it, so every write that changes the new count reloads it).
**Deletes.** None — nothing becomes dead.
**Next adds.** None named.

### Reach

None — no new path into existing code; the three statuses already occur.

### Scale

At the map's Scale (3,000 Sources, a census Source with 60 graphs): one more integer add per grouped row in the existing read, one more varint per progress row on the wire. No new read, key or invalidation.

### Edges

- **Assumptions.** `FiledCount ≤ PromotableCount` per graph, since both fold the same rows and `COUNT(ic.subject_id) ≤ COUNT(*)` (the unique accepted-claim index gives at most one accepted claim per Subject). T-1 holds it on every case.
- **Neighbors.** 0 of N → In progress; N−1 of N → In progress; N of N → Promoted; primary 0 with bridges → In progress; provisional claim → not filed (AC-1.7). T-1, T-4.
- **Removed inputs.** A claim taken back (undo promote) lowers `FiledCount` through the same invalidation; the graph returns to In progress. Deleting the one unpromoted card lowers `PromotableCount`; the graph becomes Promoted. Both follow from the existing reload; T-1's cases are per-state.
- **Real data.** None — no table or seed drives the rule beyond the four primary kinds.
- **Untrusted size.** None — counts from SQL `COUNT`.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/evidencegraphs` | `Progress.PromotableCount int32` *(new)*, comment: "the primary-kind Subjects (`vocabkey.IsPrimaryType`: person, event, place, organization), the ones Promote can file; a graph is fully promoted when FiledCount equals it". `Progress.add`: inside the `IsPrimaryType` branch, `p.PromotableCount += n`. Fix `FiledCount`'s comment to name organization. |

### FFI

`api/proto/engine.proto` `EvidenceGraphProgress`: add `int32 promotable_count = 8;` with the comment `// Primary-kind Subjects, the ones Promote can file.` Handler `protoProgress` sets `PromotableCount: row.PromotableCount`. Regenerate with `./scripts/generate-proto.sh` and commit the generated Go and Swift.

### macOS

No view changes. `GoStore.mapEvidenceGraphProgress` maps `promotableCount: Int(row.promotableCount)`. `SourcesGraphCounts.init(progress:…)` passes `promotable: progress.promotableCount`. `L10n.Sources.graphCounts` updates its two `.counts` uses to the new arity. `SourcesListPreviews` `g1-1` gets `promotableCount: 2` so the preview still shows a Promoted row.

### Strings

No key added or removed. Translator comments change (same keys, same default values): `sources.list.status.inProgress` → "Sources evidence-status filter option: subjects, and at least one person, event, place or organization not promoted"; `sources.list.status.promoted` → "Sources evidence-status filter option: every person, event, place and organization subject promoted". Update the matching comments in `Localizable.xcstrings`.

## 7. Steps

**STEP-1 — Count promotable Subjects in the engine**
Files: `core/database/evidencegraphs/progress.go`, `progress_test.go`. Rules: `.cursor/rules/go-tests.mdc`.
Do: per Go core. Add T-1 and T-2's assertions.
Check: `scripts/test.sh go ./core/database/evidencegraphs/...` passes.

**STEP-2 — Send it over FFI**
Files: `api/proto/engine.proto`, generated files, `api/ffi/handlers/evidence_graph_progress.go`, `evidence_graph_progress_test.go`. Skill: `add-ffi-handler`.
Do: per FFI; T-3.
Check: `./scripts/generate-proto.sh` leaves no diff on a second run (it needs `protoc`, `protoc-gen-go` and `protoc-gen-swift`; a missing tool is a stop condition); `scripts/test.sh go ./api/ffi/...` passes.

**STEP-3 — Carry it in Swift stores**
Files: `GenealogyStore.swift`, `GoStore.swift`.
Do: D-6; the GoStore mapping. `FakeStore` is not changed: its computed progress leaves `promotableCount` at 0 as it leaves `filedCount`, and tests that need a status seed `graphProgressByGraph` (`.cursor/rules/swift-tests.mdc`).
Check: the app target builds (`scripts/test.sh swift -only-testing:ProvenenciaTests/SourcesModelTests` compiles).

**STEP-4 — Promoted only when every promotable card is filed**
Files: `SourcesGraphCounts.swift`, `L10n.swift` (`graphCounts`), `SourcesListPreviews.swift`, the Swift tests in §4. Skill: `add-swift-test`.
Do: D-4, D-5, D-7. Every `.counts(…)` site built from a progress with no `promotableCount` (`SourcesModelTests` ~760 and ~763, `SourcePageModelTests` ~1795 and ~1810, `WorkspaceSessionTests` ~679, `L10n.Sources.graphCounts`'s zero value) takes `promotable: 0`. `oneStatusPerSource`: set `promotableCount: 1` on p1, p2, bb2, m1 so `all-promoted` stays Promoted. The two status asserts at `SourcesModelTests` ~780–781 are replaced by T-4. Add T-5.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcesModelTests -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.

**STEP-5 — Comments and copy notes**
Files: `SourcesModel.swift` (`EvidenceStatus` doc), `SourcesGraphCounts.swift` (`status` doc), `GenealogyStore.swift` (`filedCount`'s comment names organization; `promotableCount`'s comment as Go's), `core/database/effects/registry.go` (`ReadEvidenceGraphProgress`'s comment: "the Subject, promotable, filed and Observation counts"), `L10n.swift` and `Localizable.xcstrings` (comments per Strings). Skill: `add-localized-string`.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-6 — Version and docs**
Files: `docs/promote-graph-alignment.md` (§9, per the DoD), `VERSION`, `core/version.go`, every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj` (minor bump together: the next minor above `main`'s `VERSION`); `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve.

Commits: one per behavior, subject a full imperative sentence ("Show a graph as Promoted only once every card on it is promoted.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/evidencegraphs/progress_test.go` `TestFiledCounts` | Add `PromotableCount` to every `want` row and the list/get comparison: Unfiled 1, Filed 1, Provisional 1, Bridge 0, Mixed 2. New case "Partial": two persons, one accepted, plus a participation → Subject 3, Promotable 2, Filed 1 | AC-1.3, AC-1.4, AC-1.7, D-1, D-3 |
| T-2 | Go | same file, the list/get case near line 235 | `wantDef`, `wantJones` and `wantOne` carry `PromotableCount` (default graph 2, Jones 1, as its fixture's kinds give) | D-3 |
| T-3 | Go | `api/ffi/handlers/evidence_graph_progress_test.go` `TestListEvidenceGraphProgress` | One-place fixture → `GetPromotableCount() == 1`, `GetFiledCount() == 0` | D-2 |
| T-4 | Swift | `SourcesModelTests.swift` `graphProgressCopyMatchesBoard` | `.counts(subjects: 10, observations: 2, promotable: 10, filed: 9)` → `.inProgress`; `promotable: 10, filed: 10` → `.promoted`; `subjects: 1, promotable: 0, filed: 0` → `.inProgress`; `promotable: 5, filed: 0` → `.inProgress` | AC-1.1, AC-1.2, AC-1.4, AC-1.5 |
| T-5 | Swift | `SourcesModelTests.swift` `statusFilterMatchesTheBadge` | `g-smith` gets `promotableCount: 7, filedCount: 7`, so `s1` (Jones in progress, Smith promoted) stays In progress. Add Source `s3` (`source(id: "s3", title: "Parish", typeID: "t1", hasArtifact: true)`, appended to `sources`) with graph `g-nine` (`subjectCount: 10, promotableCount: 10, filedCount: 9`) and Source `s4` (`title: "Will"`, same shape) with graph `g-done` (`subjectCount: 3, promotableCount: 3, filedCount: 3`). Expect: `s3` → `.inProgress`, `s4` → `.promoted`; In progress filter → `Set(["s1", "s3"])`; Promoted filter → `["s4"]` | AC-1.1, AC-1.2 |

AC-1.6 stays covered by the existing `notStarted` asserts in `graphProgressCopyMatchesBoard`.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `SourcesModelTests`, `SourcePageModelTests`, `WorkspaceSessionTests` (enum arity).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated: `docs/promote-graph-alignment.md` §9, beside "nothing for Skip", one line: on the Sources list a graph reads Promoted once every primary-kind Subject on it has an accepted claim; a skipped row keeps it In progress; bridges are not counted
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a Source whose one Evidence graph has at least three person cards. Promote all but one; on the Promote page leave the last row on **Skip**. The Sources list's Status column and the Source page's graph card read **In progress**; the status filter **Promoted** does not list the Source.
2. Promote the last card. The same places read **Promoted**.
3. On a graph with two promoted persons and a relationship card between them, the status reads **Promoted**.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Swift test fixture with `filedCount > 0` and no `promotableCount` now reads In progress | STEP-4 lists the known ones; the test run finds the rest |
| Progress not reloaded after a promote | Unchanged path: `FiledCount` already changes on the same writes |

**Stop and report if:**

- `Progress.add` no longer reads `vocabkey.IsPrimaryType` per grouped row, or `loadProgress` no longer groups by type.
- Proto field number 8 is taken on `EvidenceGraphProgress` at your base.
- `./scripts/generate-proto.sh` cannot run for a missing tool.
- A test shows `FiledCount > PromotableCount` for any graph.
- Making a test pass needs a change to a view, a string's default value, or `EvidenceStatus.aggregate`.

## 12. Open questions

None.

## 13. PR

**Title:** S20-44 — Promoted means every card is promoted
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-44-promoted-every-card.md`.
