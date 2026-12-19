# S20-47 — Promote auto-selects only on what identifies a record

**Status:** Planned
**Spike / slice:** Spike 20 · Batch 26 — Promote auto-selects only on what identifies a record
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the Promote page draws the same rows and warnings; only which record a row starts on, and when one warning shows, change)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-47-auto-select-on-identity`
**Version bump:** patch — a bugfix to Promote's proposal ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (regenerating the proto), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/match-rules.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** working rules "(Batch 26) A person is auto-selected only when their name lines up", "(Batch 26) An event is auto-selected only when one of its participants lines up", "(Batch 26) A row Promote does not auto-select starts on nothing", "(Batch 26) Two rows set to New are not warned that they look the same", "(Batch 3) \"Places\" and \"offers\" are what the Promote page shows"; the map's [S20-47 scope entry](../deployment-plan.md#s20-47--promote-auto-selects-only-on-what-identifies-a-record); [`matching-model.md`](../../../matching-model.md#the-stack); [`promote-graph-alignment.md`](../../../promote-graph-alignment.md) §2 and §5
**Planned:** 2026-12-18 against `main` @ `95687ae`
**Review:** [`S20-47-auto-select-on-identity.review.md`](S20-47-auto-select-on-identity.review.md) — Fits with changes; Ready with changes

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

On the Promote page, a census's nameless people (a head's father and mother, recorded with a sex and a birth place only) are auto-selected onto people of the same generation elsewhere in the tree. Their births are auto-selected first, on type, year and place, and pull the people along; a census residence is auto-selected onto another family's residence on type and year alone. After this PR a person is auto-selected only when their name lines up, and an event only when one of its participants (a person or an organization) lines up. Both stay suggestions otherwise: a pair that clears the bar but not its requirement still suggests its neighbors' records, so a nameless person, which has no name to look up, keeps its suggestions (user, 2026-12-18). The check that warns two rows set to New "look the same" is removed, at the user's request (2026-12-18).

**What stays.** Every weight, the bar, the bands and every score; places and organizations (Batch 3); named people and their events; the warnings for two rows on one record and for a taken record; decided rows.

## 2. User stories

Fixtures use `matchregistry.Default().AlignConfig()`; scores were measured on a prototype at the planning base.

**US-1.** As a researcher promoting a census, I see a nameless person and their birth as suggestions, not auto-selected onto someone in my tree.

Fixture N ("nameless"): layer person `s-p` (sex male, no name), birth event `s-b` (type birth, date 1840) with `s-p` as its subject, place `s-eng` (toponym England) as the birth's location. Canon: `h-p` John Jones, male, subject of birth `h-b` (1840) at `h-eng` (England).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Fixture N | `s-p` and `s-b` have no target and `Start()` is empty; `h-p` is `s-p`'s first alternative at 3.350 with no shortlist candidates of its own, `h-b` is `s-b`'s at 4.000. `s-eng` is placed on `h-eng`. At the base: `s-p` placed (3.350), `s-b` placed (5.800) |
| AC-1.2 | Fixture N with `s-b` undated | `s-p` and `s-b` have no target. At the base: both placed (2.350, 3.800) |
| AC-1.3 | Fixture N with no `s-eng` | `s-p` and `s-b` have no target. At the base: both placed (3.350, 4.300) |
| AC-1.4 | Fixture N with `s-p` named "John Jones" | `s-p` on `h-p` and `s-b` on `h-b`, as at the base |
| AC-1.5 | Fixture N with `s-p` named "John" (given part only) | `s-p` on `h-p` at 4.779, as at the base: a partly agreeing name meets the rule (Out: the half match) |

**US-2.** As a researcher, an event of new people is a suggestion, and an event of people already in my tree is still auto-selected.

Fixture R ("residence"): Fixture N with `s-p` named "John Smith", plus residence `s-r` (type residence, 1881) with `s-p` as principal at place `s-leeds` (Leeds); the canon adds residence `h-r` (1881) with `h-p` as principal at `h-york` (York).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Fixture R | `s-r` has no target; `h-r` is its first alternative at 2.500. At the base: placed (2.500) |
| AC-2.2 | Fixture R with `s-p` named "John Jones" | `s-r` on `h-r` (4.025), as at the base |
| AC-2.3 | Layer event `e` (residence, 1881) whose only participant is organization `o` (name "Calgary Club"), linked by `organization_participation`; canon `h-e` (residence, 1881) with `h-o` "Calgary Club" | `o` on `h-o` and `e` on `h-e` |
| AC-2.4 | AC-2.3 with `o` named "Medicine Hat Lodge" | `o` and `e` have no target; `h-e` is `e`'s first alternative |
| AC-2.6 | `TestOrganizationsPromote`'s census rows: a residence whose only participant is a household, placed on the household of the same name | The residence is placed with its household, as at the base: an organization placed on its name alone is a participant that lines up (Batch 3) |
| AC-2.5 | Every existing test in `core/graphalign`, `core/database/promotealign`, `core/database/promote`, and `api/ffi/handlers -run 'Promote|Align'`, the ones §8 rewrites aside | Passes unchanged (the prototype moved none) |

**US-3.** As a researcher, two rows I set to New are never warned that they look the same.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Two layer persons "John Smith", empty canon | Neither row is flagged a possible duplicate. At the base: each names the other |
| AC-3.2 | Promote page: rows c and d come back flagged as each other's duplicates, and both are set to New | Neither row shows a warning (`duplicateNote` nil) |
| AC-3.3 | A row loses its record to another row (`ReasonTaken`), and two rows are set to one record | Each still shows the "has also been selected to be promoted to" warning, as today |
| AC-3.4 | A decided row whose best other candidate has no name, or is an event with no participant lined up, and leads it by more than `SettleMargin` | No conflict warning (`ConflictWithFixed` false). A named rival that leads still flags it (`TestDecidedRowTheNeighborsContradict`) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `graphalign.Rules.Requires`, the registry's entries and its inventory rows (Batch 26 rules 1–2) | STEP-1, STEP-2, AC-1.*, AC-2.* |
| The walk, the settle pass, a row's start and a decided row's conflict warning read the requirement; an unmet pair still suggests (Batch 26 rule 3) | STEP-2, AC-1.1, AC-2.1, AC-3.4 |
| Graph alignment's look-alike check between rows that would be New goes (Batch 26 rule 4) | STEP-3, AC-3.1 |
| The app's `.alsoNew` warning and its string go; the proto comment stops describing it | STEP-3, STEP-4, AC-3.2, AC-3.3 |
| The matching documents and `add-match-rule` (a recipe for a placement requirement) say so | STEP-5 |

| Out | Home |
| --- | --- |
| A given name alone partly agreeing with a full name (AC-1.5) | [`docs/ideas/promote-ranking.md`](../../../ideas/promote-ranking.md#a-missing-name-part-counts-as-half-a-match) |
| A requirement for places and organizations beyond their empty entries | not planned: Batch 3's rule keeps an organization's name alone; a place is identified by its toponym |
| The accept bar, bands, weights, `segment.UnplacedAlike` | not planned: the user chose rules over thresholds (2026-12-18) |
| The proto's `possible_duplicate` fields themselves | not planned: still sent for shared and taken records; only the comment changes |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Rules | `core/graphalign/rules.go` `Rules` | No per-kind requirement |
| Registry | `core/matchregistry/alignment.go` `defaultAlignment` | No requirement |
| Score | `core/graphalign/align.go` `score` (`:282`), `segments` (`:646`), `linkSegment` | `score` does not know which link type each result came from |
| Walk | `align.go` `walk` (`:460`), `place` (`:379`) | Places a popped pair whose `score` clears `AcceptBar` and whose handle is free; only `place` nominates a neighbor's candidates, so a Subject with no shortlist keys (a nameless person) is reached only through a placed neighbor |
| Settle | `align.go` `settle` (`:488`) | Releases a placed pair under the bar, or when the first free candidate leads by `SettleMargin` |
| Conflict flag | `rows.go` `proposal`, `bestNonAssigned` (`:238`) | Flags a decided row when its best other candidate leads by `SettleMargin`, apart from settling |
| Row start | `core/graphalign/rows.go` `proposal` (`:13`); `types.go` `Row.Start` | `Start` begins a weak unplaced row on `Alternatives[0]` |
| Look-alike check | `rows.go` `flagAlikeNewRows` and the helpers Deletes lists; `align.go` `links` (last caller `newPairSegments`) | Flags two would-be-New rows that clear the bar against each other |
| Swift note | `macos/App/Features/Promote/PromoteFlow.swift` `DuplicateNote.alsoNew`, `noteDuplicates` (`:526`); `PromoteView.swift` `duplicateTitle` (`:352`); `L10n.swift` `L10n.Promote.duplicateNewTitle`; `Localizable.xcstrings` `promote.warning.duplicateNewTitle` | The "looks the same" warning |
| Tests | `core/graphalign/align_test.go` `TestPossibleDuplicates` (`:1247`), `TestNewDuplicateIsSymmetricOnATie` (`:1306`), `TestNewEventsDisagreeWhenTheirParticipantsDo` (`:1318`), `TestNewDuplicateCheckComparesDirectedNeighborsByEnd` (`:1742`), `TestNewDuplicateCountsANeighborOnce` (`:2655`); `invariants_test.go` `tiedLookAlikeEvents` (`:128`, also in `TestAlignInvariants`) | Test the look-alike check |
| Tests | `core/matchregistry/registry_test.go` `TestAlignmentSection`, `TestShortlistSection` (its `check` closure); `alignment_test.go` `TestShortlistKeysAreBuilt`; `inventory_test.go` `TestKnobInventoryMatchesRegistry`; `core/segmentcompare/segmentcomparetest/terms.go` `PartKeys`, `terms_test.go` `TestKeysMatchSeededBridges` | Guard the section; build test keys |
| Proto | `api/proto/engine.proto` `PromoteGraphAlignmentRow.duplicate_of_subject_id` comment (`:2457`) | Describes the look-alike check |
| Tests | `macos/ProvenenciaTests/PromoteFlowTests.swift` `duplicateNotesNameTheOtherRowAndItsRef` (`:913`); `L10nResolutionTests.swift` (`:138`) | Expect `.alsoNew` and its string |
| Docs | `docs/matching-model.md` "The stack" (`:35`, `:37`), glossary (`:95`), knob inventory; `docs/promote-graph-alignment.md` §2 items 5 (`:35`) and "Possible duplicates" (`:54`), §5 steps 2 and 5 (`:106`, `:109`); `.agents/skills/add-match-rule/SKILL.md` Layer 6 bullet and recipes; `core/vocabkey/vocabkeytest/vocabkeytest.go` `LayerMatch` comment (`:17`); `.agents/skills/add-seeded-vocabulary/SKILL.md` "Adding a primary kind" table (`:153`) | Describe the bar alone and the look-alike check |

**Precedent.** S20-05 ([#1231](https://github.com/Jake-Robins-Studios/provenencia/pull/1231)) changed `segments` in the same files; copy its test style. A registry section of per-kind maps of slices follows `shortlist.Rules` `Words` (one inventory row, every kind held to `vocabkeytest.Built` by `TestShortlistKeysAreBuilt`).

**Measured at the planning base.** A prototype of D-1 to D-6 and D-9 reproduced every §2 number, kept `s-p`'s suggestion with loader-like candidates, and moved no test outside the five look-alike tests (§4).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Rules.Requires` is two per-kind maps, `Properties` and `Links` (Codebase fit); a pair meets its kind's lists when one listed property agrees or partly agrees (`Outcome.Matches()`) or one link of a listed bridge type lines up (its segment `Outcome.Matches()`; an unplaced neighbor's segment counts only when that neighbor meets its own kind's `Properties`). Either list suffices; empty lists need nothing | Batch 26: per-kind registry rules, not branches | A minimum own-evidence number — it hides what it stands for |
| D-2 | Registry: `Properties` person `name`, event, place and organization empty; `Links` event `participation`, `organization_participation` (user, 2026-12-18), person, place and organization empty. Every primary kind has a key in both maps, held by T-1b | A new kind fails a test until its requirement is decided | Leaving kinds out |
| D-3 | `segments` returns each result with the layer link's key, the neighbor's kind and whether it was unplaced (`keyedSegment`); `score` computes `met` once per scoring and stores it on `cand` | A link's type is only known there | Re-walking the links in `walk` — a second rule |
| D-4 | `(*state).placeable(c)` (score at least `AcceptBar`, and `met`) gates `walk` (before `lostContest`, so an unmet pair never marks a row taken) and `settle`'s keep. `(*state).rival(sk, except, free)` is the best candidate other than `except` that is `placeable` and, when `free`, whose handle no row holds; `settle` releases when `rival(sk, hid, true)` leads by more than `SettleMargin`, and `proposal` flags `ConflictWithFixed` when `rival(sk, hid, false)` does | One rule for both `SettleMargin` readers | Warning of unmet rivals — the guesses Batch 26 removes |
| D-5 | `proposal`'s unplaced branch keeps its `best.score >= Bands.Weak` test and adds `&& best.met`; an unmet best leaves `AssessNone`, so `Row.Start` (unchanged) begins the row unset. Alternatives and score are as today | Batch 26 rule 3 | A new `Row` field — the band already decides the start |
| D-6 | `flagAlikeNewRows` and everything only it reaches go (Deletes). `flagSharedHandles` and `ReasonTaken`'s flag stay | Batch 26 rule 4 | Applying the requirement to the check — the user asked for the warning to go |
| D-7 | `DuplicateNote` becomes a struct `{otherName, ref}`; `noteDuplicates` names a proposed duplicate only when the other row has a record; `PromoteView` calls `L10n.Promote.duplicateTitle(name:ref:)` where it shows the note (`:271`) and `duplicateTitle(_:)` goes | Batch 26 rule 4 reaches a taken row's partner set to New too | Keeping `.alsoNew` for taken rows — the same words the user called confusing |
| D-8 | `TestShortlistSection`'s `check` closure becomes a file-level `checkLead(t, reg Registry, kind vocabkey.SubjectType, lead vocabkey.PropertyKey)` in `registry_test.go` (weighted, not `Derived`); `TestAlignmentSection` runs it on each `Requires.Properties` entry and checks each `Requires.Links` type is in `connectrules.BridgeTypeKeys()` with a `connectrules.Bridges()` pair that has the kind at one end | A misspelt or derived key would require the impossible | A second checker |
| D-9 | In `walk`, a Subject's first popped pair that clears the bar but is unmet suggests: `place`'s neighbor loop moves to `(*state).tell(sk, hid, reason, placing)`, and `suggest` runs it with `placing` false, which skips placed and fixed neighbors. Once per Subject (`state.suggested`) | User, 2026-12-18: suggestions stay | Seeding from neighbors' shortlists in `promotealign` — a second nominating rule |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `graphalign.Requires{Properties map[vocabkey.SubjectType][]vocabkey.PropertyKey; Links map[vocabkey.SubjectType][]vocabkey.SubjectType}` *(new)*, `Rules.Requires Requires` *(new)* in `rules.go` | type, field | `shortlist.Rules` `Words`; `segmentcompare.Rules.Gates` | Same shape as `Words`, one inventory row per map; a gate scales support, this decides placement. Bridge types are `vocabkey.SubjectType` constants |
| `func (q Requires) Met(kind vocabkey.SubjectType, r subjectcompare.Result, lined func(vocabkey.SubjectType) bool) bool` *(new)* | func | `subjectcompare.Result.Conflicts` | Reads `r.Properties` the same way |
| `keyedSegment{key vocabkey.BridgeKey; kind vocabkey.SubjectType; unplaced bool; segmentcompare.Result}` *(new)*, unexported, in `align.go` beside `segments` (`ns.Kind`; `unplaced` when `placedOf` finds no handle for the neighbor) | type | `segmentcompare.Result` | `score` needs the key and the neighbor's standing; the layer 5 result has neither |
| `cand.met bool` *(new)*, `state.suggested map[string]bool` *(new)* | field | `cand.score`; `state.releasedFrom` | Set beside them |
| `(*state).tell` *(new, from `place`'s loop)*, `(*state).suggest(sk string, hid []byte)` *(new)* | func | `place` | `place` keeps its first lines and calls `tell(sk, hid, reason, true)` |
| `(*state).placeable(c *cand) bool` *(new)*, `(*state).rival(sk string, except []byte, free bool) *cand` *(new)* | func | the bar checks in `walk` and `settle`; `bestNonAssigned` | Replace them; `bestNonAssigned` keeps its unplaced-row caller, without `except` |
| `segmentcomparetest.OrgPartKeys() (organization, event vocabkey.BridgeKey)` *(new)* | test helper | `PartKeys`, `RelKeys` | The same builder for `organization_participation` |

**Deletes.** `PromoteView.duplicateTitle(_:)`. `rows.go`: `wouldBeNew`, `flagAlikeNewRows` and its call in `proposal`, `pair`, `pair.lowerThan`, `alikeNew`, `newPairSegments`; `align.go`: `links` (no caller left; `compare` keeps its caller `compareSegments`). Tests: `TestNewDuplicateIsSymmetricOnATie`, `TestNewEventsDisagreeWhenTheirParticipantsDo`, `TestNewDuplicateCheckComparesDirectedNeighborsByEnd`, `TestNewDuplicateCountsANeighborOnce`. Swift: `DuplicateNote.alsoNew` and its branch in `noteDuplicates`, `L10n.Promote.duplicateNewTitle`, the `promote.warning.duplicateNewTitle` catalog entry and its `L10nResolutionTests` line. `tiedLookAlikeEvents` stays for `TestAlignInvariants`, renamed `tiedEvents`; its doc reads "two new events whose subject role has two neighbor pairs that match equally, and whose witness role has the one pair of the first. The neighbors' refs run in opposite orders on the two events."
**Next adds.** A requirement for another kind edits its entries in the two maps; no inventory row is added (`add-match-rule` "Add a placement requirement", STEP-5).

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An unplaced row whose best candidate is in the weak band but unmet | `Row.Start`, `PromoteFlow` | Starts unset with its alternatives; its first such pair suggests to its unplaced neighbors (D-9) |

### Scale

At the map's Scale (60 household graphs of about 6 members), `Met` reads results the score already built. A suggestion runs once per Subject within `place`'s bound (TopK plus ties, at most TieCap, per neighbor), so nominations at most double. Removing `flagAlikeNewRows` removes a pass over every pair of would-be-New rows. No `go-perf` budget changes.

### Edges

- **Assumptions.** Scores are unchanged, so queue order and `TestAlignInvariants` (order-free rows) hold; an unmet pair is popped, suggests once, and is skipped. A suggested `via` shows only once its Subject is placed (`viaOf`). An unplaced participant lines up only when it meets its own requirement (D-1), whatever `segment.UnplacedAlike` and later person weights allow.
- **Neighbors.** Each is an AC: named and given-only persons (AC-1.4, AC-1.5), no name (AC-1.1 to AC-1.3), events through a person, an organization or none (AC-2.1 to AC-2.4), a household's residence (AC-2.6). Places and decided rows (`anchor`): unchanged.
- **Removed inputs.** None: scores are unchanged.
- **Real data.** Two registry lists, each key checked by T-1b. Settling's rival clause reached no fixture at the shipped weights; the conflict flag does (AC-3.4).
- **Untrusted size.** None new: `Met` walks lists already built for the score.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/graphalign` `rules.go` | `Requires`, `Met`, `Rules.Requires` (D-1); doc comments say a kind's empty lists need nothing beyond the bar; `SettleMargin`'s doc says the rival is one that could be placed |
| `core/graphalign` `align.go` | `score` sets `c.met` with `Requires.Met(kind, r, lined)`; `lined(t)`: a returned segment has `key.Type == t` and `Outcome.Matches()`, and, if `unplaced`, `Requires.Met(seg.kind, seg.Neighbor, none)` (`none` always false). D-3, D-4, D-9; `links` deleted |
| `core/graphalign` `rows.go` | `proposal` per D-4 (the conflict flag) and D-5; look-alike code deleted (D-6) |
| `core/graphalign` `types.go` | `RowFlags.PossibleDuplicate` doc: drop its clause about two rows that would both be new records. `Assessment` doc: "the band of the placed handle, or of an unplaced row's best candidate when it meets its kind's requirement; no-match otherwise" |
| `core/matchregistry` `alignment.go` | `Requires` per D-2, with `// decided: user, 2026-12-18 (S20-47)`; the empty entries cite "Batch 3: a name alone places an organization" and "a toponym identifies a place" |

### FFI

`api/proto/engine.proto`: the `duplicate_of_subject_id` comment reads "With possible_duplicate: the other row on this layer this one may be the same as (it took the handle this row wanted, or holds the same handle)." Regenerate with `./scripts/generate-proto.sh` on the macOS machine STEP-4 needs (it has `protoc`, `protoc-gen-go` and `protoc-gen-swift`); do not hand-edit generated files. No field or handler change.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Duplicate note | `PromoteFlow.DuplicateNote` | `macos/App/Features/Promote/PromoteFlow.swift` | D-7: `struct DuplicateNote: Equatable, Sendable { var otherName: String; var ref: String }`; `noteDuplicates`'s second loop keeps the `if let ref = other.target.handleRef` branch and drops the `else if` |
| Warning title | `PVCallout` title | `PromoteView.swift:271` | `L10n.Promote.duplicateTitle(name: note.otherName, ref: note.ref)` |

States, layout and accessibility: as today.

### Strings

Removed: `L10n.Promote.duplicateNewTitle` and `promote.warning.duplicateNewTitle` in `Localizable.xcstrings` ([`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)). No new key.

## 7. Steps

**STEP-1 — The requirement and its registry entries**
Files: `core/graphalign/rules.go`, `core/graphalign/rules_test.go` *(new)* (package `graphalign_test`), `core/matchregistry/alignment.go`, `core/matchregistry/registry_test.go` (imports `connectrules`), `core/matchregistry/alignment_test.go`, `docs/matching-model.md` (knob inventory). Skill: `add-match-rule` ("Add a knob").
Do: D-1, D-2, D-8. Add inventory rows `alignment.Requires.Links` and `alignment.Requires.Properties` after `alignment.SettleRounds`: the D-2 entries, "decided: user, 2026-12-18 (S20-47)", "what must line up before a pair of the kind is placed". Add T-1, T-1b.
Check: `scripts/test.sh go ./core/graphalign/ ./core/matchregistry/` passes.

**STEP-2 — The walk, settling and a row's start read it**
Files: `core/graphalign/align.go`, `core/graphalign/rows.go`, `core/graphalign/rules.go`, `core/graphalign/align_test.go`, `core/segmentcompare/segmentcomparetest/terms.go`, `terms_test.go`.
Do: D-3, D-4, D-5, D-9; `OrgPartKeys` built as `PartKeys` is, with `Link{Type: vocabkey.BridgeOrganizationParticipation, End: vocabkey.PropertyOrganization, Other: vocabkey.PropertyEvent}` and the reverse, and its `TestKeysMatchSeededBridges` row. Add T-2, T-3 and T-6.
Check: `scripts/test.sh go ./core/graphalign/` passes, except the look-alike tests §4 lists, which STEP-3 deletes or rewrites; T-2 and T-3 fail with the `walk` change reverted locally (not committed).

**STEP-3 — The look-alike check goes**
Files: `core/graphalign/rows.go`, `core/graphalign/align.go`, `core/graphalign/types.go`, `core/graphalign/align_test.go`, `core/graphalign/invariants_test.go`, `api/proto/engine.proto` and the generated `engine.pb.go` and `engine.pb.swift` (macOS, §6 FFI). Skill: `add-ffi-handler` (regenerate).
Do: D-6, the Go Deletes and the proto comment (§6 FFI). T-4: in `TestPossibleDuplicates`, "two unplaced rows that match each other", "two unplaced rows that share a below-bar candidate" and "a row decided New and its look-alike" want `{}` and are renamed to say no row is flagged.
Check: `scripts/test.sh go ./core/graphalign/ ./core/database/promotealign/ ./core/database/promote/ ./core/matchregistry/` and `scripts/test.sh go ./api/ffi/handlers/ -run 'Promote|Align'` pass.

**STEP-4 — The app drops the "looks the same" warning**
Files: `PromoteFlow.swift`, `PromoteView.swift`, `L10n.swift`, `Localizable.xcstrings`, `PromoteFlowTests.swift`, `L10nResolutionTests.swift`. Skills: `add-localized-string`, `add-swift-test`.
Do: D-7 and the Swift Deletes; T-5 (rows c and d keep `possibleDuplicate = true` in the fixture).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PromoteFlowTests -only-testing:ProvenenciaTests/L10nResolutionTests` passes.

**STEP-5 — The documents say so**
Files: `docs/matching-model.md`, `docs/promote-graph-alignment.md`, `.agents/skills/add-match-rule/SKILL.md`, `.agents/skills/add-seeded-vocabulary/SKILL.md`, `core/vocabkey/vocabkeytest/vocabkeytest.go`.
Do (each passage at the line §4 gives, rewritten, not added beside):
- `matching-model.md` "The stack": what to place is "the accept bar and the kind's requirement"; the look-alike sentence at `:37` goes; after `:39` one paragraph: a pair is placed only when it meets `alignment.Requires` (a person's name agrees or partly agrees; an event has a person or organization participant that lines up); other properties and links add to the score but cannot stand in; such a pair is offered, never placed, and suggests its neighbors' records once. Glossary: **requirement**, after **accept bar**.
- `promote-graph-alignment.md`: §2 item 5 — a row below the bar "or short of its kind's requirement" starts unset; only a weak row that meets it starts on its best match. "Possible duplicates" — only two rows on one handle are warned; the link-key sentence goes; end with "Two rows that would both be new records are not compared (user, 2026-12-18): two records for one person are merged later." §5 steps 2 and 5 add the requirement to placing and to keeping, and "a free rival that could be placed".
- `add-match-rule`: the Layer 6 bullet (`SKILL.md:35`) drops the look-alike check and says a pair is placed only when it meets its kind's `Requires`; a recipe "## Add a placement requirement" after "Add a shortlist key": edit the kind's lists in `core/matchregistry/alignment.go` with a source comment (every primary kind keeps a key in both maps), update the inventory row, keep `TestAlignmentSection` passing, add a `TestRequiresMet` row; the description names "a placement requirement".
- `vocabkeytest.LayerMatch`'s comment and `add-seeded-vocabulary`'s "Adding a primary kind" `LayerMatch` row add `Alignment.Requires` beside `Subject.Weights`.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-47-auto-select-on-identity.md` and `scripts/lint.sh` pass.

**STEP-6 — Docs**
Files: `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note); `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj`.
Do: per the Definition of done; bump the patch version (0.98.1 → 0.98.2 at the planning base; the next patch after `main`'s).
Check: `python3 scripts/check-plan-docs.py` on this plan passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Auto-select a person on Promote only when their name lines up."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/graphalign/rules_test.go` `TestRequiresMet` *(new)*, table | a kind with empty lists → true; both lists non-empty, only a link lined → true; person with `name` listed and the name agree, partial, unknown, conflict → true, true, false, false; event with `participation` listed and `lined(participation)` true / false → true / false; `lined(location)` true only → false | D-1 |
| T-1b | Go | `core/matchregistry/registry_test.go` `TestAlignmentSection`; `alignment_test.go` `TestRequiresKindsAreBuilt` *(new)* | D-8's checks on the shipped registry; the kinds keyed in `Requires.Properties` and in `Requires.Links` each equal `vocabkeytest.Built(vocabkeytest.LayerMatch)`, as `TestShortlistKeysAreBuilt` checks its maps | D-2, D-8 |
| T-2 | Go | `align_test.go` `TestRequiresBeforePlacing` *(new)*, table on Fixture N and R (§2), `canon.Candidates` set by hand as the loader would (none for a nameless person), through `Align` | AC-1.1 to AC-1.5 and AC-2.1, AC-2.2: target, handle, first alternative and its score, `Start()`; a row with Fixture N and `segment.UnplacedAlike` lowered to 0.5 in its config: `s-b` stays unplaced | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-2.1, AC-2.2, D-5 |
| T-3 | Go | `align_test.go` `TestEventPlacedThroughItsOrganization` *(new)* | AC-2.3, AC-2.4. Layer and canon Subjects of kind `organization` with `vals(textProp("organization_name", "Calgary Club"))`, events with `vals(termProp("event_type", "residence"), dateProp(1881))`; the link `link{a: org, b: event}` from `segmentcomparetest.OrgPartKeys()`, joined with `bridge(org, event, l)` and `edge(hOrg, hEvent, l)`; metas `subjectcomparetest.Metas()`; candidates through `alignWith` (the shortlist keys `organization_name`) | AC-2.3, AC-2.4, D-2 |
| T-4 | Go | `align_test.go` `TestPossibleDuplicates` | the taken case still names `s-a`; two "John Smith" rows, empty canon → no flags | AC-3.1, AC-3.3 |
| T-6 | Go | `align_test.go` `TestConflictWithFixedNeedsAPlaceableRival` *(new)* | `TestDecidedRowTheNeighborsContradict`'s fixture (`:1212`) with `h-gracie` nameless → `ConflictWithFixed` false; as it stands → true | AC-3.4, D-4 |
| T-5 | Swift | `PromoteFlowTests.swift` `duplicateNotesNameTheOtherRowAndItsRef` | `note("c")` and `note("d")` are nil after both are set New; `b` and `a` read `DuplicateNote(otherName:ref:)` as today's `.sharesHandle` did | AC-3.2, AC-3.3, D-7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestGracieObituaryGolden`, `TestAlignInvariants`, `TestOrganizationsPromote` (AC-2.5, AC-2.6), `TestDecidedRowTheNeighborsContradict`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`flagAlikeNewRows`, `alikeNew`, `newPairSegments`, `duplicateNewTitle`, `alsoNew`, "look-alike check", "score alike", "would be new records"); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: matching-model.md, promote-graph-alignment.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. In the dogfood project, open the Promote page of a census Evidence graph that records a head's parents with a sex and a birth place and no name. Their rows, and their births' rows, read "Select where this promotes"; open a nameless person's menu: the same-generation person the page used to pick is among the choices, and a record in the tree with no name shows its research label there (`matchMenusUseConclusionTitles` covers the title).
2. On the same page, the census's residence row reads "Select where this promotes" unless one of its people is auto-selected onto someone in the tree.
3. The head's row, whose name matches a person already in the tree, is auto-selected as before, with their birth.
4. Set two persons with the same name to New: no "looks the same" warning shows. Set two rows to one record: the "has also been selected to be promoted to" warning shows.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A dogfood graph's real event is no longer auto-selected | Batch 26 rule 2; the record stays the row's first choice |
| Suggestions spread further than placements did | D-9's once-per-Subject bound; AC-2.5 |

**Stop and report if:**

- A test other than the four in Deletes and `TestPossibleDuplicates`' three cases changes result (AC-2.5).
- A §2 score differs from the number written.
- `segments` has a caller other than `score` at your base.
- The requirement cannot be read in `score` without a second walk of the links (D-3).

## 12. Open questions

None.

## 13. PR

**Title:** S20-47 — Promote auto-selects only on what identifies a record
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-47-auto-select-on-identity.md`.
