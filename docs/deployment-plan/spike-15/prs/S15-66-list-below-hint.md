# S15-66 — Boards flag a list field set below the Source

**Status:** Blocked — on board S15-D35
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D35](../design/S15-D35-list-below-hint.md), board not drawn yet
**Board:** — (record the agreed frames here when the board is agreed)
**Depends on:** S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)), S15-64 (landed [#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959)), S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)), S15-D35
**Blocks:** —
**Branch:** `s15-66-list-below-hint`
**Version bump:** minor, 0.61.0 (today's `VERSION`) → **0.62.0** (or the next minor after `main`'s `VERSION` when you rebase): boards below the Source say when the source list misses a value, with a new wire field ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (wire field and handler test only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** working rules "The list entry reads the Source; a board flags a list field set below it", "A format reads a field from the nearest level that holds it", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits" ([`../deployment-plan.md`](../deployment-plan.md#working-rules)); [`docs/citation-formats.md`](../../../citation-formats.md)
**Planned:** 2026-11-30 against `main` @ `e399712`
**Review:** [`S15-66-list-below-hint.review.md`](S15-66-list-below-hint.review.md)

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

A Source's source list entry reads every field from the Source alone, while its full and short citations read a field from the nearest level that holds it. So a field the source list reads, typed on an Artifact, graph or Citation and not on the Source, prints in the citations and is silently missing from the source list entry. After this PR, that value's saved row on the board says so, and the researcher moves the value themselves.

**Why now.** Slice 11 made every field readable at every level (S15-62), so filing a list field one level too low became easy and invisible. The map's rule "The list entry reads the Source; a board flags a list field set below it" binds this PR.

**What stays.** Saving such a value: it is a hint, never a refusal. Every other row, caption, mark and menu item. The Source page's own board, its Artifact and graph rows, and the Copy Source sheet show no hint. Rendering does not change.

## 2. User stories

**US-1.** As a researcher, when I type a field the source list reads on an Artifact, graph or Citation and the Source has none, I see on that row that the source list will not print it, so I can type it on the Source.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Census type, list form `{meta.jurisdiction}. {source.date:year} census[, {meta.schedule}].`; the Source holds no Jurisdiction; an Artifact holds Jurisdiction "Kansas. Calder County" | The Artifact board's Jurisdiction entry has `ListBelow` true; the row draws the hint under its value |
| AC-1.2 | AC-1.1, and the Source holds Jurisdiction "Kansas" | `ListBelow` false; no hint |
| AC-1.3 | AC-1.1, and the Source's Jurisdiction is marked unknown | `ListBelow` false |
| AC-1.4 | The Artifact holds Line number "14", which the list form does not read | `ListBelow` false |
| AC-1.5 | A graph holds Schedule "Population" (read inside a group in the list form); the Source holds none | The graph board's Schedule entry has `ListBelow` true |
| AC-1.6 | A Citation and its Artifact both hold Jurisdiction; the Source holds none | `ListBelow` true on both boards; the Citation's row shows "Overrides Artifact: …" and then the hint |
| AC-1.7 | The Artifact has no Jurisdiction of its own (it only inherits, or is empty) | `ListBelow` false |
| AC-1.8 | The Source's own board, with Jurisdiction set | `ListBelow` false on every Source entry |
| AC-1.9 | The Artifact sheet in add mode: Jurisdiction typed and saved onto the draft board | The engine's draft re-read sets `listBelow`; the row shows the hint before the sheet's Save |
| AC-1.10 | A row with the hint, in inline edit | The editor shows no hint; it returns when the edit ends |
| AC-1.11 | VoiceOver on a row with the hint | The hint is read after the value; the warning icon is not read |

## 3. Scope

| In | Covered by |
| --- | --- |
| Engine: `ListBelow` on a board entry (LB-2) | STEP-1, AC-1.1 – AC-1.9 |
| Wire: `list_below` on `MetadataWorkspaceEntry` | STEP-2, AC-1.1 |
| Swift: `listBelow` on `CatalogMetadataEntry`, mapped; a draft board's re-read copies it | STEP-3, AC-1.9 |
| The hint on a saved row at rest, on every board below the Source (LB-1, LB-3, LB-4, LB-W1) | STEP-4, AC-1.1, AC-1.6, AC-1.10, AC-1.11 |
| `docs/citation-formats.md` says lower boards flag a list field set below the Source | STEP-5 |

| Out | Home |
| --- | --- |
| A **Move to Source** button or menu item | not planned (user, 2026-11-30: the researcher moves the value) |
| The hint on the Source page's Artifact and graph rows, the Artifacts list, the Source's own board | not planned (rule "Boards flag needed fields": only the boards flag; the Source page's details draw no mark) |
| The hint on an empty or inherited row | not planned (rule: "this owner has one") |
| Refusing such a value | not planned (rule: a hint, never a refusal) |
| The Copy Source sheet's board | not planned (a Source board: never flagged) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board entry | `core/database/sourcemetadata/sourcemetadata.go` `WorkspaceEntry` | Carries `Annotation`, `Inherited`, `StaysWithoutValue`; nothing for the list form |
| Board build | `sourcemetadata.go` `buildBoards`, `boardInput`, `buildEntries` (its `place` closure) | `place` sets `Inherited` and `StaysWithoutValue` on every emitted entry from `in.above` and `in.needs` |
| Needs per level | `core/database/sourcemetadata/annotation.go` `levelNeeds`, `needsAt`, `fieldAt` | `fieldAt` drops a field target whose `Level` is not `""` or the board's level, so below the Source a list-form target (`Level` `ListFormLevel`) is never seen |
| List form's level | `core/citationformat/builtins.go` `ListFormLevel` | The one declaration; the parser sets it on every field target of the list form |
| "Answers above" | `annotation.go` `annotate` (`first := citationformat.Missing(…, above)`) | The precedent for asking whether a target answers in the levels above the owner; an unknown value answers |
| Draft boards | `sourcemetadata.go` `ListDraftWorkspace` → `buildBoards` | Draft values are the owner's own rows (`draftRows`); no change needed for the flag to follow a draft |
| Wire | `api/proto/engine.proto` `MetadataWorkspaceEntry` (fields 1–14) | No list flag |
| Handler | `api/ffi/handlers/metadata.go` `metadataEntryProto` | Maps every entry field |
| Swift entry | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry`; `macos/App/Platform/GoStore.swift` `mapMetadataEntry` | No list flag |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `copySettled` | Copies `requirement` on every row, and `mark`, `displayText`, `openHref` on rows with a value in both; would drop a new flag |
| Saved row | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `savedRow` (its `display:` closure), `MetadataBoardOverridesCaption`, `MetadataBoardCaption` | At rest: value, then the overrides caption. `MetadataBoardCaption` draws text only |
| Hosts | `MetadataDraftHost` (Artifact sheet, graph form, Citation metadata sheet, Copy Source); `macos/App/Features/Sources/SourcePageMetadataHost.swift` | Every board below the Source is a draft host in a sheet |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.metadataOverrides` (`sources.page.metadataOverrides`) | The caption precedent |
| Tests | `sourcemetadata_test.go` `TestListWorkspacesInherited`, `TestListDraftWorkspaceInherited`; `api/ffi/handlers/metadata_test.go` `TestMetadataBoardInherited`; `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`; `MetadataDraftHostTests.swift` `aReReadCopiesWhatTheEngineSettles` | Cover `Inherited` end to end; the shapes to copy |

**Precedent.** S15-64 ([#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959)) added `Inherited` the same way: computed in `buildEntries`' `place` from `in.above`, one wire field, one Swift property, one caption under the saved value. Copy its path and test shapes; do not copy its inherited row (this PR adds no row).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A hint only: no Move to Source write, button or menu item (user, 2026-11-30) | The boards below the Source are sheets that save with their owner; a cross-owner write there needs its own design | An immediate RPC; a write drafted into every owner's Save |
| D-2 | The flag covers every field the list form reads, needed or used, at any chain position (user, 2026-11-30) | A value below the Source never prints in the list either way | Needed fields only |
| D-3 | `ListBelow` is set when the board's level is not `ListFormLevel`, the entry has its own value (`Value != nil`, any mark), the field is a list-form target, and that target is missing in `in.above` by `citationformat.Missing`, as `annotate` asks of `first` | The engine decides the rows (rule); an unknown Source value answers, as it does in a render | Reading `Rows[LevelSource]` directly — `Nearest` and `Resolve` are the only readers of rows by level |
| D-4 | `needsAt` collects the list-form targets into `levelNeeds.listTargets` only when `level != citationformat.ListFormLevel`; `fieldAt` is unchanged | One pass over the chains it already walks; no read is added | A second parse of the formats; widening `fieldAt`, which would put list fields' needs on lower boards |
| D-5 | The flag rides `WorkspaceEntry` beside `Inherited`, set in `place`; not on `Annotation` | It is about where the value sits, not what a format asks; `Annotation` is shared with the Source date | A field on `Annotation` |
| D-6 | Swift draws `entry.listBelow` and decides nothing; `MetadataDraftHost.copySettled` copies it with `mark` and `displayText` (rows with a value in both) | One engine rule (rule "No client-side copy of an engine rule"); a draft's re-read is where it changes | Computing it in Swift from `requirement` |
| D-7 | The hint shows at rest only, under the overrides caption, through `MetadataBoardCaption(…, lineLimit: 2, isWarning: true)`; the editor draws none | LB-1, LB-2; one caption view on the board | A new row view; a `PVCallout` (brief non-goals) |
| D-8 | The copy is the board's; until it is agreed, the brief's § 2.1 sentence | One string for the visible hint and its spoken form | — |

**Rules this plan bends.** None. The rule "The list entry reads the Source; a board flags a list field set below it" was rewritten to D-1 and D-2 with this plan (user, 2026-11-30).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceEntry.ListBelow` *(new)* | field | `WorkspaceEntry.Inherited` | A separate fact on the same struct, set in the same `place` |
| `levelNeeds.listTargets map[uuid.UUID]citationformat.Target` *(new)* | field | `levelNeeds.heads` | Extends the per-level needs read once per (type, level) |
| `MetadataWorkspaceEntry.list_below = 15` *(new)* | proto field | `stays_without_value = 13` | Wire for the new fact |
| `CatalogMetadataEntry.listBelow: Bool = false` *(new)* | Swift property | `staysWithoutValue` | Same mapping path |
| `MetadataBoardCaption.isWarning: Bool = false` *(new)* | parameter | `MetadataBoardCaption` | Extends the board's one caption: a leading `PVIcon(.warning, size: 11)` in `PVColor.warning`, hidden from VoiceOver |
| `L10n.Sources.metadataListBelow` *(new)* | key | `L10n.Sources.metadataOverrides` | New sentence |

**Builds on.** S15-64's `place` and `above`; `citationformat.Missing` as `annotate` uses it; `ListFormLevel` as the one declaration of the list form's level.
**Deletes.** None — nothing becomes dead.
**Next adds.** A later Move to Source (if ever wanted) reads `listBelow` to offer itself, from the row's "⋮" menu (`MetadataBoardRowMenu`).

### Reach

None — no new path into existing code; the hint appears on rows the sheets already draw.

### Scale

At the map's Scale (a Source of 60 Artifacts and 60 graphs, each board up to 30 entries; a Citation board in the composer): no new read or write. `needsAt` runs once per (type, level) as today and adds one map. Per own-valued entry, one `Missing` call on a one-target requirement: at most 30 per board, 3,600 for a Source workspace read of 120 boards, against `above`'s in-memory maps. A draft board's re-read is unchanged in count.

### Edges

- **Assumptions.** `fieldAt` keeps list-form targets off lower boards' needs: D-4 leaves it alone, so no list field gains a dot or a refusal to dismiss below the Source (T-1 "no need below"). `above` lacks the owner's own level, so a Citation's own value never answers its own check; a list-form target names the Source level, so only the Source answers (T-1).
- **Neighbors.** Source holds the field → no flag (AC-1.2). Source marked unknown → no flag (AC-1.3). Field read only by the full or short form → no flag (AC-1.4). Read inside a list group → flag (AC-1.5). Chain `{meta.author_sort|meta.author}`: the Source holds Author, the Artifact holds Author for sorting → Author for sorting is flagged (the list prints the Source's Author, not this value) and Author is not (T-1).
- **Removed inputs.** A Source value cleared → the next board read flags the lower rows; a Source value typed → the flags go. Boards are re-read on every write and reopen (no cache holds the flag beyond the board's own read).
- **Real data.** The seeded list forms read 28 distinct fields. Those commonly typed below the Source: Jurisdiction (census, certificates, court and land records), Schedule (census), Repository, Coverage; and `url` in the website type's list form, where a website Source's list entry prints the page's URL, so a URL on its Artifact is flagged by design.
- **Untrusted size.** None — the targets come from the type's parsed formats, already bounded by the format parse.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` `annotation.go` | `levelNeeds.listTargets` *(new)*; `needsAt` fills it for every field target (by id) with `t.Level == citationformat.ListFormLevel`, any position, only when `level != citationformat.ListFormLevel` |
| `core/database/sourcemetadata` `sourcemetadata.go` | `WorkspaceEntry.ListBelow bool` *(new)*; `place` in `buildEntries` sets it per D-3 |

### FFI

`api/proto/engine.proto` `MetadataWorkspaceEntry`: `bool list_below = 15; // the source list reads this field from the Source, which has no value, and this owner has one`. `metadataEntryProto` sets it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

Board: S15-D35 (LB-1 – LB-4, LB-W1). The inventory below is the brief's.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Saved row | snowflake | `MetadataBoardView.savedRow` `display:` | After `MetadataBoardOverridesCaption`, `if entry.listBelow` draws the caption, padded as the overrides caption, identifier `"\(prefix).\(fieldID).listBelow"` |
| Row caption | snowflake | `MetadataBoardCaption` | Gains `isWarning`: `HStack(alignment: .firstTextBaseline)` of the icon and the text |
| Warning icon | component | `PVIcon(.warning)` | As `SourceTypeFormatsSection`'s warning line places it |

States: no hint on the Source page's board (its entries are never flagged), on empty or inherited rows, or in edit. Accessibility: the caption is read as text after the value, the icon hidden (LB-4).

### Strings

L10n keys *(new)*: `L10n.Sources.metadataListBelow` = the board's hint (brief: "Not in the source list: it reads this field from the Source."), key `sources.page.metadataListBelow`, comment naming the board row.

## 7. Steps

**STEP-1 — The engine flags the entry**
Files: `core/database/sourcemetadata/annotation.go`, `sourcemetadata.go`, `sourcemetadata_test.go`.
Do: D-3, D-4, D-5; T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/...` passes.

**STEP-2 — The wire carries it**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/metadata.go`, `metadata_test.go`. Skill: `add-ffi-handler`.
Do: § 6 FFI; `./scripts/generate-proto.sh`; T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — Swift reads and keeps it**
Files: `GenealogyStore.swift`, `GoStore.swift`, `MetadataDraftHost.swift`, `macos/ProvenenciaTests/CatalogFixtures.swift` (`catalogMetadataEntry` gains `listBelow: Bool = false`), `MetadataRequirementMappingTests.swift`, `MetadataDraftHostTests.swift`. Skill: `add-swift-test`.
Do: D-6; T-4, T-5.
Check: `xcodebuild test` (as `scripts/check-pr.sh` runs it) passes the two suites.

**STEP-4 — The row shows the hint**
Files: `MetadataBoardView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-7, D-8, § 6 macOS, § 6 Strings.
Check: the app builds; manual check 1–4.

**STEP-5 — Docs**
Files: `../deployment-plan.md` (map row status), `completed.md`, this plan (status, Landed note), `../design/S15-D35-list-below-hint.md` → `../design/archive/`, `../design/README.md`, `docs/citation-formats.md` (one sentence where the list form reads the Source: lower boards flag a list field set below it).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-66-list-below-hint.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListWorkspacesListBelow` *(new)*, table-driven over `vocabWorld`; type list form `{meta.jurisdiction}[, {meta.schedule}]. {meta.author-sort\|meta.author}.`, full form `{meta.line-number}` | Artifact own Jurisdiction, Source none → true; Source "Kansas" → false; Source unknown → false; Artifact own Line number → false; graph own Schedule → true; Citation and Artifact own Jurisdiction → true on both; Artifact inherits only → false; Source board → false everywhere; Source Author + Artifact Author sort → Author sort true, Author false; Artifact's Jurisdiction entry has no need (Annotation zero) | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.8, D-3, D-4 |
| T-2 | Go | same file, `TestListDraftWorkspaceListBelow` *(new)* | Draft board for a new Artifact (Parents: the Source) with draft Jurisdiction → true; a `NewSource` board with draft Jurisdiction → false | AC-1.9, AC-1.8 |
| T-3 | Go | `api/ffi/handlers/metadata_test.go` `TestMetadataBoardListBelow` *(new)* | `GetSourceWorkspace` over a type whose list form reads a field the Artifact holds and the Source does not → that Artifact board entry's `GetListBelow()` true; the Source board's false | AC-1.1 |
| T-4 | Swift | `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift` `mapsListBelow` *(new)* | Wire entry with `listBelow` true → `CatalogMetadataEntry.listBelow` true; unset → false | AC-1.1, D-6 |
| T-5 | Swift | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` `aReReadCopiesTheListFlag` *(new)* | `set` with a reply whose row has a value and `listBelow` true → the row's `listBelow` true; a reply without the row → unchanged | AC-1.9, D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestDraftBoardScenarios` and `MetadataDraftHostParityTests` (the scenario file compares whole boards).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated: docs/citation-formats.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with the seeded Census type:

1. Make Source "1880 census, Calder County" with no Jurisdiction. Add Artifact "Page 12, image 1"; on its sheet type Jurisdiction "Kansas. Calder County" and Line "14", and save each row. Jurisdiction shows the hint under its value; Line does not. Save the sheet, reopen it: the hint is still there.
2. On the same sheet, edit Jurisdiction inline: no hint while editing; Cancel brings it back (AC-1.10). With VoiceOver, the row reads the value, then the hint, and not the icon (AC-1.11).
3. Type Schedule "Population" on an Evidence graph: its row shows the hint. In the composer, open a Citation's metadata sheet, type Jurisdiction: "Overrides Artifact: Kansas. Calder County" and then the hint (AC-1.6).
4. On the Source page type Jurisdiction "Kansas. Calder County". Reopen the Artifact sheet: no hint. **Copy source-list entry** includes it. The Source page's own Metadata section never shows the hint. Resize the window across 1600pt with a sheet open: nothing moves.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The hint is read before the value or twice | LB-4; checked in manual check 2 |
| A draft row keeps a stale flag after its value changes | It refreshes with the re-read, as `displayText` does (T-5) |

**Stop and report if:**

- `fieldAt` or `needsAt` no longer drops list-form targets below the Source (§ 4 row "Needs per level" untrue).
- `citationformat.Missing` treats an unknown value as missing.
- `TestDraftBoardScenarios` or `MetadataDraftHostParityTests` fails because the scenario file's boards need `list_below`: report rather than editing the file's format.
- The agreed board draws the hint anywhere § 3 lists as Out, or adds an action.

## 12. Open questions

- The S15-D35 board is not drawn. Draw it from the brief; when agreed, record it on **Board**, copy its wording into D-8 and § 6 Strings, and set status **Planned**.

## 13. PR

**Title:** S15-66 — Boards flag a list field set below the Source
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-66-list-below-hint.md`.
