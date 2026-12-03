# S17-06 — Drop the census event type; reword occupation

**Status:** Landed in [#1115](https://github.com/Jake-Robins-Studios/provenencia/pull/1115) (2026-12-02)
**Landed:** The version went 0.65.1 → 0.65.2, since `main` had passed the planned 0.64.0 → 0.64.1; `project.pbxproj` holds four `MARKETING_VERSION` entries, all bumped. Everything else is as planned.
**Spike / slice:** Spike 17 · Slice 3 — Organizations on the Evidence graph
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every view draws as before; an existing catalog's census term shows its stored label, which is the same English text)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s17-06-drop-census-event-type`
**Version bump:** patch — a seed term leaves new catalogs and three seed descriptions change; no new feature ([`docs/versioning.md`](../../../versioning.md)); the next patch after `main`'s version (0.64.0 → 0.64.1 at planning)
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rules "The `census` event type is dropped from the seed, and `occupation` is reworded", "Seed changes reach new catalogs only, with a dogfood script" ([map](../deployment-plan.md#kinds-and-vocabulary)); [organizations.md § Households](../organizations.md#households) (what a census becomes)
**Planned:** 2026-12-02 against `main` @ `491ee7e`
**Review:** [`S17-06-drop-census-event-type.review.md`](S17-06-drop-census-event-type.review.md) — round 1 Fits with changes / Not ready; round 2 Fits with changes / Ready with changes; answered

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

A new catalog no longer offers a Census Enumeration event type: a census household is now a household organization with memberships and a residence event ([organizations.md § Households](../organizations.md#households)). The `occupation` Property's description stops steering a job to an "employment event", a type that will never be seeded, and says a job held for a span is a membership in the employer. The `event_type` and `start_date` descriptions stop citing census, and `start_date` stops citing military service; the Properties page's hint stops sending employment to events. A one-off script brings the three descriptions to the dogfood project.

**Why now.** S17-04 landed organizations and Membership, so the replacement for both the census event and the employment event exists.

**What stays.** Existing catalogs keep the census term and every event typed with it; the dogfood project's census events read as before. The `census` *Source* type and its fields are untouched.

## 2. User stories

**US-1.** As a researcher, when I start a new project, I am not offered a census event type, so that I record a census household as a household.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A catalog created by this build; the Event type picker on an event card | Birth, Death, Marriage, Engagement, Baptism, Burial, Funeral, Residence, Migration, Travel; no Census Enumeration |
| AC-1.2 | The same catalog; Properties page, Occupation | Description reads D-3's `occupation` text |
| AC-1.3 | The same catalog; Properties page, Event type and Start date | Descriptions read D-3's texts; neither contains "census" |
| AC-1.4 | Properties page, the hint under Holds | Reads D-6's text; no "employment" |

**US-2.** As the dogfood user, my project keeps its census events and gets the new wording.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A catalog made at the planning base; run the script (D-5) | Prints the three `expected description properties …` lines, then `installed: 3 changes`; exit 0 |
| AC-2.2 | The same catalog, run again | No finding lines; `installed: 0 changes`; exit 0; `audit_transactions` count unchanged |
| AC-2.3 | A planning-base catalog with a seeded term's label edited (`role/mother` → "Mother!") | The three expected lines, then `label property_terms role/mother "Mother!" → "Mother"`; `nothing written`; exit 1. With `-force`: `installed: 4 changes`, exit 0 |
| AC-2.4 | A copy of the dogfood project, which holds census events, opened in the app after the script | The census event's type reads "Census Enumeration" on its card and on the Person page Timeline, as before; the Event type picker still lists it |

## 3. Scope

| In | Covered by |
| --- | --- |
| `census` leaves `seedTerms` | STEP-1, AC-1.1 |
| `event_type`, `start_date`, `occupation` descriptions reworded (D-3) | STEP-1, AC-1.2, AC-1.3 |
| Go test fixtures that type an event `census` move to `residence` (D-4) | STEP-1 |
| `SeededEventTypeTerm.census`, its `L10n.PropertyTerm` case and constant, and its String Catalog entry go (D-2) | STEP-2, AC-2.4 |
| Swift test fixtures and previews that type an event `census` move to `residence` (D-4) | STEP-2 |
| `L10n.Properties.holdsEventsHint` reworded (D-6) | STEP-2, AC-1.4 |
| `add-seeded-vocabulary` teaches retiring a seeded term and rewording a seeded description (D-7) | STEP-4 |
| Dogfood script (D-5) | STEP-3, AC-2.1–AC-2.3 |
| Docs: `seeded-vocabulary.md` §3.2 and §3.4, `conclusion-reconciliation.md` §(cardinality), `narrative-layer-data-model.md` example | STEP-4 |

| Out | Home |
| --- | --- |
| Removing the census term or retyping census events in existing catalogs | not planned (working rule: existing catalogs keep the term) |
| The `census` Source type, its fields, formats and every Source-titled fixture | not planned — a Source type, not an event type |
| A generic catalog-upgrade mechanism | not planned (standing rule, user, 2026-12-01) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Seed term | `core/database/subjectvocab/registry.go` `seedTerms` | Row `{PropertyKey: "event_type", Key: "census", Label: "Census Enumeration"}` |
| Seed descriptions | same file, `seedProperties` rows `event_type`, `start_date`, `occupation` | Cite "census" (first two) and "military service" (`start_date`); `occupation` says "a job held at a place for a span is an employment event" |
| Properties hint | `macos/App/Platform/L10n.swift` `L10n.Properties.holdsEventsHint` (`properties.inspector.holdsEventsHint`), shown by `macos/App/Features/Properties/PropertiesView.swift` | "Facts that change over time, like employment or residence, usually belong in events" |
| Skill | `.agents/skills/add-seeded-vocabulary/SKILL.md` "A seeded term the Mac app names has a Swift step too" | Teaches adding a term only; nothing on retiring one or on the dogfood script |
| Install | `core/database/subjectvocab/subjectvocab.go` `Install` | Upserts registry rows only; never deletes a row the registry lacks, so a dropped term stays in an existing catalog |
| Swift constant | `macos/App/Platform/ConclusionVocabulary.swift` `SeededEventTypeTerm.census` | `TestSwiftVocabularyMatchesGo/seeded_term_keys_are_seeded` fails once the seed drops it |
| L10n | `macos/App/Platform/L10n.swift` `L10n.PropertyTerm.resource` case `(eventType, census)`, `eventTypeCensus`; `macos/App/Resources/Localizable.xcstrings` `propertyTerm.event_type.census` | Last reader of `SeededEventTypeTerm.census` |
| Term display | `macos/App/Platform/PropertyTermDisplay.swift` `PropertyTermDisplay.name` | A product term with no `L10n.PropertyTerm` resource shows its catalog label; the String Catalog holds `en` only |
| Go fixtures (seed-dependent) | `api/ffi/handlers/person_detail_test.go` `TestListPersonEvents`; `core/database/conclusionsummaries/inputs_test.go`, `walks_test.go`; `core/database/persondetail/timeline_test.go`, `participants_test.go` | Look up the seeded `census` term. With the row removed, exactly these fail with `sql: no rows in result set` (verified at planning): `TestListPersonEvents`; `TestInputsMatchIsolatedComposition`, `TestListsRecordNoInputs`, `TestCanonicalWalks`; `TestParticipantOrder`, `TestPersonEvents`, `TestPersonEventsLifeline`, `TestPersonEventsQueryCount`, `TestPersonEventsRecordsInputs`. `TestSwiftVocabularyMatchesGo` (`api/ffi`) fails too |
| Go fixtures (pure) | `core/database/persondetail/lifeline_test.go`; `core/eventtitle/eventtitle_test.go` | Use `"census"` as an arbitrary type key; pass either way |
| Swift fixtures | `macos/ProvenenciaTests/PersonTimelineLifelineTests.swift`, `PersonTimelineContentTests.swift`, `PersonTimelinePlacementTests.swift` (comments on preview event `"3"`); `macos/App/Features/Conclusions/PersonTimelinePreviewData.swift` (events `"3"`, `"6"`, `"l\(k)"`, `"l120"`) | Type events `census` as a raw string |
| Docs | `docs/seeded-vocabulary.md` line 243 (§3.2 `occupation`), lines 338 and 340 (§3.4); `docs/conclusion-reconciliation.md` line 183; `docs/narrative-layer-data-model.md` lines 210 and 214 | Teach census and employment as event types |
| Tests | `core/database/subjectvocab/subjectvocab_test.go` `TestInstallMatchesRegistry`; `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` | Cover the seed and Swift parity; need no change |

**Precedent.** S17-04 ([#1110](https://github.com/Jake-Robins-Studios/provenencia/pull/1110)) shipped the same kind of script: copy `bin/reseed-organizations/main.go` from that PR's body ("Dogfood script" section; `gh api repos/Jake-Robins-Studios/provenencia/pulls/1110 --jq .body`) and change it as D-5 says. Do not copy its prefix check.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Drop the row from `seedTerms` | Working rule; Install never deletes, so old catalogs keep it | A `vocabkey` constant or a deny-list |
| D-2 | `SeededEventTypeTerm.census`, its `L10n.PropertyTerm` case and constant, and its String Catalog key all go | Parity requires Swift to name only seeded terms; an old catalog's term falls back to its stored label "Census Enumeration", the same text in the app's one language | Keeping a literal-key case for old catalogs |
| D-3 | New descriptions, below | Working rule wording | — |
| D-4 | In each file the §4 Go fixture rows, Swift fixture row and STEP-2 name, every `census` becomes `residence` and every `Census` becomes `Residence`: keys, labels, identifiers, fields, test and case names, messages and comments. No new `vocabkey` constant | `residence` is seeded and has no rule of its own (`lifeline`, `eventtitle`); a plain replace in the Go files passes vet and tests (verified at planning; `gofmt` realigns `inputs_test.go`'s struct) | Moving only the failing tests |
| D-5 | The dogfood script, below | Install is idempotent and audited; three description changes are expected, any other change is shown first | Raw SQL |
| D-6 | `holdsEventsHint` = `Facts that change over time usually belong in events, like a residence, or in memberships, like a job` | Same guidance as D-3's `occupation` on the same page | — |
| D-7 | `add-seeded-vocabulary` gains a paragraph "Retiring a seeded term, or rewording a seeded row", after "A seeded term the Mac app names has a Swift step too": remove the registry row; remove the `Seeded…Term` constant, its `L10n.PropertyTerm.resource` case, its label constant and its catalog key (`TestSwiftVocabularyMatchesGo` fails until they go); `Install` never deletes, so existing catalogs keep the row and show its stored label through `PropertyTermDisplay.name`; the dogfood script is the exception in "Install semantics (pinned)". That section's bullet "Call **only** from `onboarding.createCatalog`" gains: "The one exception: the uncommitted one-off script under `/bin/` a seed-changing PR hands the user for the dogfood project, which lists expected findings and stops on any other without `-force` (#1110, S17-06; standing rule, user, 2026-12-01)." The retirement paragraph points to that bullet | The next retirement finds the path in the skill the template loads | Leaving it in the spike map |

**D-3, the descriptions** (registry `Description`, verbatim):

- `event_type`: `Kind of event (birth, residence, …). Product term vocabulary.`
- `start_date`: `When a multi-day or open-ended event began (residence, voyage). Leave empty for instantaneous events that only need Date.`
- `occupation`: `Trade or skill set, as a record's occupation column gives it (carpenter, software developer). A job held for a span is a membership in the employer, not an occupation. More than one value is allowed.`

**D-5, the script.** `bin/reseed-s17-06/main.go` *(new, gitignored by `/bin/`, never committed; source and command in the PR body)*. `go run -tags fts5 ./bin/reseed-s17-06 -project <dir> [-force]`. It is #1110's script with these changes: the usage string and temp-dir name say `reseed-s17-06`; the prefix check goes with `prefixes`, `seededOrgKey`, `prefixLines`, `catalog.types` and the then-unused imports; `-force`'s help reads `pass unexpected label and description differences`; a finding whose line is `description properties <key> …` with key `event_type`, `start_date` or `occupation` prints with the prefix `expected ` and never blocks; any other finding without `-force` exits 1 with `nothing written`. The header comment says what it updates (D-3) and that the census term is left in place. It passes `gofmt` and `go vet`.

**Rules this plan bends.** `add-seeded-vocabulary` "Install semantics (pinned)": `Install` is called only from `onboarding.createCatalog` → D-5 runs it on the dogfood project → the standing rule (user, 2026-12-01; map working rule "Seed changes reach new catalogs only, with a dogfood script") → STEP-4 writes the exception into that bullet (D-7).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `bin/reseed-s17-06/main.go` *(new, not committed)* | throwaway script | #1110's `bin/reseed-organizations` | It is that script, adapted; neither is committed (standing rule) |

**Builds on.** `subjectvocab` registry and `Install`; `add-seeded-vocabulary` (no test restates a seed row: `TestInstallMatchesRegistry` covers the change); `PropertyTermDisplay`'s catalog-label fallback.
**Deletes.** `seedTerms` census row; `SeededEventTypeTerm.census`; the `(SeededPropertyKey.eventType, SeededEventTypeTerm.census)` case and `L10n.PropertyTerm.eventTypeCensus`; `propertyTerm.event_type.census` in `Localizable.xcstrings`; `census` and `employment` in `seeded-vocabulary.md` §3.4.
**Next adds.** None named.

### Reach

- **An existing catalog's census term.** Origin `provenencia`, now absent from the registry and from L10n. `PropertyTermDisplay.name` shows its catalog label; the picker lists it from catalog rows; delete stays refused for a seeded term. AC-2.4 checks it.

### Scale

None — no write, list or loop changes.

### Edges

- **Assumptions.** No runtime code reads `seedTerms` except `Install` (tests read it), so a `provenencia` term the registry lacks breaks no lookup.
- **Neighbors.** `residence` keeps its seed row and L10n; `TestSwiftVocabularyMatchesGo` holds both directions of parity.
- **Removed inputs.** Old catalogs lose only the L10n route for one term; the text shown is the same.
- **Real data.** The registry goes from 11 to 10 `event_type` terms; the dogfood diff is the three D-3 descriptions (AC-2.1).
- **Untrusted size.** None — no new read.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/subjectvocab` | `registry.go`: D-1, D-3 |

### FFI

None — no method or message changes.

### macOS

None — no view changes; D-2 removes one constant and one string.

### Strings

Removed: `L10n.PropertyTerm.eventTypeCensus` (`propertyTerm.event_type.census`, "Census Enumeration"). Changed: `L10n.Properties.holdsEventsHint` (D-6), value in `L10n.swift` and `Localizable.xcstrings`. No new keys.

## 7. Steps

**STEP-1 — Seed and Go fixtures**
Files: `core/database/subjectvocab/registry.go`; the Go fixture files in §4 (both rows). Skill: `add-seeded-vocabulary`.
Do: D-1, D-3, D-4.
Check: `rg -n -i census api/ffi/handlers/person_detail_test.go core/database/conclusionsummaries/inputs_test.go core/database/conclusionsummaries/walks_test.go core/database/persondetail/timeline_test.go core/database/persondetail/participants_test.go core/database/persondetail/lifeline_test.go core/eventtitle/eventtitle_test.go` prints nothing; `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/ffi/handlers/...` passes. (`TestSwiftVocabularyMatchesGo` fails until STEP-2.)

**STEP-2 — Swift**
Files: `ConclusionVocabulary.swift`, `L10n.swift`, `Localizable.xcstrings`, `PersonTimelinePreviewData.swift` (its doc example reads "Residence at Bremen"), `PersonTimelineLifelineTests.swift`, `PersonTimelineContentTests.swift`, `PersonTimelinePlacementTests.swift`. Skills: `add-localized-string`, `add-swift-test`.
Do: D-2, D-4, D-6.
Check: `rg -n -i employment macos/App` prints nothing; `rg -n -i census macos/App/Platform/ConclusionVocabulary.swift macos/App/Features/Conclusions/PersonTimelinePreviewData.swift macos/ProvenenciaTests/PersonTimeline*.swift` prints nothing, and `rg -n 'event_type.census|eventTypeCensus' macos` prints nothing; `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/ -run TestSwiftVocabularyMatchesGo` passes; Xcode tests pass.

**STEP-3 — Dogfood script**
Files: `bin/reseed-s17-06/main.go` *(new, gitignored)*.
Do: D-5. Build the old catalog: `git archive 491ee7e | tar -x -C <tmp>`; in `<tmp>/bin/mkold/main.go` a throwaway program calls `database.Create(<out>, "Old.provenencia")` then `subjectvocabtest.Install`; run it with `CGO_ENABLED=1 go run -tags fts5 ./bin/mkold <out>` from `<tmp>`. Copy the catalog twice; in one, set the `role/mother` term's label to "Mother!" with `sqlite3`, or a throwaway Go `UPDATE property_terms` where `sqlite3` is missing (`cp -r` makes each copy). Count `audit_transactions` before and after each run the same way. `-project` is `<out>/Old.provenencia`.
Check: the runs print as AC-2.1–AC-2.3 say; outputs go in the PR body.

**STEP-4 — Docs and version**
Files and text:
- `docs/seeded-vocabulary.md` line 243 reads `occupation          text          trade or skill set, as a record's occupation column gives it; a job held for a span is a membership in the employer, not an occupation; cardinality \`multiple\`; unlocked on person`; §3.4 drops `census` and `employment`.
- `docs/conclusion-reconciliation.md` line 183: "employments, residences and military service as **events** with spans (`residence` is already an event type)" becomes "residences as **events** with spans, employments and military service as **memberships** in the organization"; "a job held at a place for a span is an employment event" becomes "a job held for a span is a membership in the employer".
- `docs/narrative-layer-data-model.md` line 210: `event_type = census` becomes `event_type = residence`; line 214: "the census **event**" becomes "the residence **event**". The section title and the Source row stay.
- `.agents/skills/add-seeded-vocabulary/SKILL.md`: D-7.
- `VERSION`, `core/version.go`, `MARKETING_VERSION` (both entries in `macos/Provenencia.xcodeproj/project.pbxproj`); `docs/deployment-plan/spike-17/completed.md`, the map row in `docs/deployment-plan/spike-17/deployment-plan.md`, this plan.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`. `check-plan-docs` warns that the `bin/` paths are missing; they are gitignored, so the warnings are expected.

Xcode tests and `scripts/check-pr.sh` run on the implementer's Mac (`ship-pr`).

Commits: one per Step, each one behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

The seed rows are covered by `TestInstallMatchesRegistry`; no test restates them or checks that `census` is absent (`add-seeded-vocabulary`).

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `TestInstallMatchesRegistry` (unchanged) | Install writes the registry without the census row and with D-3's text | AC-1.1–AC-1.3, D-1, D-3 |
| T-2 | Go | `TestSwiftVocabularyMatchesGo` (unchanged) | Swift names no unseeded term; every seeded term has wording | D-2 |
| T-3 | Go | The §4 Go fixture tests, moved | Same results with `residence` | D-4 |
| T-4 | Swift | `PersonTimelineLifelineTests`, `PersonTimelineContentTests`, `PersonTimelinePlacementTests`, moved | Same results with `residence` | D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `persondetail`, `conclusionsummaries`, `TestSwiftVocabularyMatchesGo`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Sweep: `rg -n -i 'employment event|`employment`|census\W+event|event_type = census' docs/*.md` and `rg -n -i employment macos/App` have no hit
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] The dogfood script's source, command and STEP-3 outputs are in the PR body; the script is not committed
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain docs and skill updated: seeded-vocabulary.md §3.2, §3.4; conclusion-reconciliation.md; narrative-layer-data-model.md; add-seeded-vocabulary (D-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. AC-1.1, AC-1.2, AC-1.3, AC-1.4: create a new project. On an Evidence graph, add an event card and open its Event type picker: no Census Enumeration. On the Properties page, read Occupation, Event type and Start date, and the hint under Holds (AC-1.4).
2. AC-2.1, AC-2.2, AC-2.3: run the STEP-3 runs and compare their output with the ACs; it goes in the PR body.
3. AC-2.4 (the user, at hand-off): run the script on a copy of the dogfood project. Open it: a census event's card and its Person page Timeline row read "Census Enumeration"; the picker still offers it; Occupation reads the new wording.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A seed label the user edited in the dogfood project is overwritten | D-5 shows every unexpected finding and stops without `-force` |
| A fixture moved to `residence` changes a result | `residence` has no rule of its own (§6 Edges); T-3 and T-4 catch it |

**Stop and report if:**

- #1110's body cannot be fetched: ask for access; do not rebuild the script from D-5.

- A test other than those §4 names fails once the census row is gone.
- A Go or Swift path other than `Install` reads `seedTerms` or `SeededEventTypeTerm` for display, so an old catalog's census term shows something other than "Census Enumeration".
- The String Catalog holds a language other than `en` at your base.
- The script's clean run on a planning-base catalog prints a finding other than the three expected lines.

## 12. Open questions

None.

## 13. PR

**Title:** S17-06 — Drop the census event type; reword occupation
**Body:** objective in one sentence; what shipped against each US; AC evidence; the dogfood script, its command and its STEP-3 outputs; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-06-drop-census-event-type.md`.
