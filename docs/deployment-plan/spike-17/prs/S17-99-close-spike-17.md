# S17-99 — Close Spike 17 as a decisions note

**Status:** Planned
**Spike / slice:** Spike 17 · Spike close
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: docs only; no view changes)
**Board:** —
**Depends on:** every other Spike 17 row, all Landed or Descoped at the planning base (last landed: S17-21, [#1180](https://github.com/Jake-Robins-Studios/provenencia/pull/1180); S17-13 descoped 2026-12-07)
**Blocks:** —
**Branch:** `s17-99-close-spike-17`
**Version bump:** none — docs only; no product change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md)
**Rules that bind:** —
**Context:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md) "Spike close — checklist" and "Retarget"; [`ship-pr`](../../../../.agents/skills/ship-pr/SKILL.md) § 8 "Finish" step 2 (the close's last commit); precedent commits `85f3cc3cc` (the S16-99 plan) and `659bd0d1f` (its close); [`archive/spike-16/README.md`](../../archive/spike-16/README.md) (shape to match)
**Planned:** 2026-12-07 against `main` @ `c806063`
**Review:** [`S17-99-close-spike-17.review.md`](S17-99-close-spike-17.review.md) — Fits with changes / Ready with changes, one round, no blocker open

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

Spike 17 is finished: every row of its map has landed or been descoped. This PR closes it as Spike 16 was closed. `docs/deployment-plan/spike-17/` becomes `docs/deployment-plan/archive/spike-17/README.md` *(new)*, a short decisions note and nothing beside it. The organization model, which only the spike's design doc holds today, graduates to a new section of `docs/conclusion-layer-data-model.md`. The two open ship-log follow-ups move to an ideas file; the rest are dropped with a reason. Every link into the deleted folder is retargeted.

**Why now.** S17-21 (#1180) was the last open feature row, and the user descoped S17-13 on 2026-12-07.

**What stays.** No product code, test, string or schema changes. Code comments that name a Spike 17 PR or brief id stay: they link nothing.

## 2. User stories

**US-1.** As a contributor, I find Spike 17 among the completed spikes as one decisions note.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `ls docs/deployment-plan/archive/spike-17/` | Exactly `README.md` |
| AC-1.2 | `find docs/deployment-plan/spike-17 -type f` after STEP-6 | Only `prs/S17-99-close-spike-17.md` and `prs/S17-99-close-spike-17.review.md`; `ship-pr` step 2 removes them |
| AC-1.3 | `docs/deployment-plan/README.md` § Current and § Completed | Current holds the Spike 18 paragraph and no "Spike 17"; the first Completed row is Spike 17, above Spike 15 |
| AC-1.4 | The note | 30 – 80 lines; headings Decisions, Refused, Leftovers |

**US-2.** As a contributor or a planning agent, I read the organization model in a domain doc, not in a deleted spike folder.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `grep -n '^#' docs/conclusion-layer-data-model.md` | `# 9. Organizations and households` with `## 9.1 Shape`, `## 9.2 The membership window`, `## 9.3 Households`; the old 9 – 14 read 10 – 15, and `## 12.1` – `## 12.5` read `## 13.1` – `## 13.5` |
| AC-2.2 | `docs/data-model-source-interpretation-conclusion.md` "worked examples" link | Opens `#13-cross-layer-examples` |

**US-3.** As a contributor, when I follow any link in the repo, it does not land on a deleted Spike 17 file.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | T-1 at STEP-7 | No broken link the base did not already have, outside `docs/deployment-plan/spike-17/` |
| AC-3.2 | T-2 at STEP-7 | No Markdown link outside `docs/deployment-plan/spike-17/` targets `spike-17/` without `archive/spike-17` |

**US-4.** As a contributor, no follow-up a Spike 17 review left open disappears with the ship logs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | §6 Re-home's Key | Found once in its file |
| AC-4.2 | Each phrase of §6 Drop phrases | Found in the note |

## 3. Scope

| In | Covered by |
| --- | --- |
| `# 9. Organizations and households` in `conclusion-layer-data-model.md`; later sections renumbered; the one inbound anchor fixed | STEP-1, AC-2.1, AC-2.2 |
| Decisions note `archive/spike-17/README.md` *(new)* | STEP-2, AC-1.1, AC-1.4 |
| Open follow-ups re-homed; `docs/ideas/README.md` summary | STEP-3, AC-4.1 |
| Inbound links retargeted | STEP-3, STEP-4, AC-3.1, AC-3.2 |
| `docs/deployment-plan/README.md` Current and Completed | STEP-5, AC-1.3 |
| Delete the rest of `spike-17/`: map, map review log, `README.md`, `completed.md`, `organizations.md`, `working-labels.md`, `design/`, the 19 other plans with their review and ship logs | STEP-6, AC-1.2 |

| Out | Home |
| --- | --- |
| A dogfood bar pass | Not planned ([`plan-spike`](../../../../.agents/skills/plan-spike/SKILL.md) "`S{N}-99`": a merged PR is checked) |
| Keeping `organizations.md` or `working-labels.md` in the archive | Not planned (user, 2026-12-07): the organization rules graduate (D-1); the working-label rules are already in `conclusion-layer-data-model.md` §6, `macos-client-patterns.md` and `promote-graph-alignment.md` |
| The household line (S17-13) | Dropped (user, 2026-12-07); recorded under the note's Refused |
| Fixing the re-homed follow-up, or any dropped nit | `event-titles-review.md` / not planned |
| Links broken before this PR outside `spike-17/` | Not planned: T-1 compares against the base |
| Removing `docs/deployment-plan/spike-17/` with this plan and its log | `ship-pr` § 8 "Finish" step 2 (D-7), not the implementer |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Map | `docs/deployment-plan/spike-17/deployment-plan.md` | Every PR row Landed or Descoped except S17-99. Its Working rules are the source of the note's Decisions |
| Spike folder | `docs/deployment-plan/spike-17/` | `README.md`, `deployment-plan.md`, `deployment-plan.review.md`, `completed.md`, `organizations.md`, `working-labels.md`, `design/` (`README.md`, `archive/` with 11 briefs and one review log), `prs/` (19 plans besides this one, each with a review log and a ship log) |
| Organization model | `docs/deployment-plan/spike-17/organizations.md` | The only prose home of the bridges' shape, the membership window and the household exception. The code holds them in `core/database/persondetail/window.go` `membershipWindow`, `timeline.go` `orgEvents` and `organizationtypes.go` `orgTypes`; the vocabulary is already in `docs/seeded-vocabulary.md` §3.12 – §3.13 |
| Domain doc | `docs/conclusion-layer-data-model.md` | Sections `# 8. Places and Locations` then `# 9. Canonical merge` … `# 14. Documentation ownership`; line 432 cites "§13 item 5". `docs/data-model-source-interpretation-conclusion.md:230` links `conclusion-layer-data-model.md#12-cross-layer-examples` |
| Inbound links | `rg -n -o '\[[^]]*\]\([^)]*spike-17/[^)]*\)' --glob '!docs/deployment-plan/spike-17/**' .` | 7 links in 5 files, each in §6 Retarget |
| Index | `docs/deployment-plan/README.md:53` | § Current: the Spike 17 paragraph (two links), then the Spike 18 paragraph. § Completed starts at Spike 15 |
| Ideas | `docs/ideas/event-titles-review.md`; `docs/ideas/README.md:49` | Its "Two builders" bullet names `handles.go` but not `eventMatchTitle`'s ref branch or `projectCanonicalEntity` |
| Ideas sweep | `rg -n 'S17-[0-9]+' docs/ideas/` | No idea file is finished by Spike 17; every line naming a Spike 17 PR is past tense |

**Precedent.** `659bd0d1f` and `44d055dc5` closed Spike 16 the same way: one `archive/spike-N/README.md` with Decisions, Refused, Leftovers; re-homes; retargets; one Completed row; the folder emptied but for the plan and its review log. Do not copy its Known traps or Skill changes sections: this spike has no audit and no skill change.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The organization model graduates to `conclusion-layer-data-model.md` as `# 9. Organizations and households`, §6 Domain section text, copied as written; the archive holds `README.md` only. | User, 2026-12-07. | Keeping `organizations.md` in the archive |
| D-2 | The new section is numbered 9, after Places, and sections 9 – 14 move to 10 – 15 (§6 Renumber). | Organizations sit beside Places; only one link and one `§` reference name a moved section. | An unnumbered or `8.5` section |
| D-3 | The note is §6 Decisions note, copied as written; `YYYY-MM-DD` is the date the file is written. | Distilled from the map's Working rules; the implementer transcribes. | Distilling during the PR |
| D-4 | Follow-ups are re-homed and dropped exactly as §6 Leftovers says. | Triaged against the code at the planning base. | Re-triaging during the PR |
| D-5 | Retargets follow §6 Retarget in `archive-docs` "Retarget"'s forms. A miss T-1 finds is fixed the same way: a map or design-doc link goes to the note's `#decisions` or the live domain doc; a plan, brief or ship log link becomes plain text naming its PR. | Plans and briefs have no archive copy. | Linking git commits |
| D-6 | § Current keeps the Spike 18 paragraph unchanged and loses the Spike 17 paragraph; § Completed gets §6 Index text as its first row. | Spike 18 is open. | — |
| D-7 | Commits: STEP-1 to STEP-6 "Close Spike 17 as a decisions note."; a STEP-7 fix is its own commit. The last commit is `ship-pr` § 8 step 2's, which records the ship log and removes `docs/deployment-plan/spike-17/` with this plan. The implementer does not delete this plan. | `ship-pr` owns that commit. | A separate delete commit |
| D-8 | This plan reaches `main` before the branch is cut, and the implementer does not edit it, so `check-pr.sh`'s plan-docs step never lints its links into the deleted map. Gate evidence: `scripts/check-pr.sh` PASS on macOS; elsewhere every step but xcode-test and swift-warnings, plus CI's macOS job green. | No Swift change; xcode-test fails off macOS by design. | Requiring a Mac for a docs PR |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `docs/deployment-plan/archive/spike-17/README.md` *(new)* | file | `docs/deployment-plan/archive/spike-16/README.md` | Same shape, another spike |
| `# 9. Organizations and households` *(new)* | doc section | `# 8. Places and Locations` in the same file | Extends the domain doc that owns Conclusion kinds; no doc holds organizations |

**Builds on.** `archive-docs` close checklist and its link comparison; `ship-pr` step 2; `85f3cc3cc`.
**Deletes.** Everything in `docs/deployment-plan/spike-17/` but this plan and its review log; the Spike 17 paragraph of `docs/deployment-plan/README.md`.
**Next adds.** Spike 18's close follows `archive-docs` the same way. A later organization type exception is an `orgTypes` entry.

### Reach

None — docs only; no new path into product code.

### Scale

None — no write, list or loop changes.

### Edges

None — no rule, comparison or algorithm changes.

### Schema

None — no catalog change.

### Go core

None — no Go change.

### FFI

None — no wire change.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

### Domain section

STEP-1. Insert this text in `docs/conclusion-layer-data-model.md` directly before the `# 9. Canonical merge` heading (which becomes `# 10.`), followed by a `---` line and a blank line, as the sections around it are separated.

```markdown
# 9. Organizations and households

An organization is a body a person belonged to: a regiment, an employer, a congregation, a school, a household. It is a fourth primary kind beside person, event and place, and is promoted, listed, searched and opened like them. Its Properties, bridges and terms are in [`seeded-vocabulary.md`](seeded-vocabulary.md) §3.12 – §3.13.

## 9.1 Shape

- **An organization has a name and a type:** `organization_name` (text, multiple) and `organization_type` (term). It has no period, no `part_of` and no `succeeded_by`.
- **A person belongs through a membership.** `organization_membership` joins a person to an organization, with a `membership_role` and the four event date Properties. The role is on the association key: a change of role is a new membership, and two records of one role in one organization merge at Promote. The key avoids the bare word "membership", which means a Subject's place in a handle (§5).
- **An organization takes part in an event through organization participation,** a bridge of its own with no Properties, not person participation with another end.
- **Organizations reach places only through events.** No organization-to-place bridge exists; `connectrules` refuses the pair. A household at a house is a `residence` event the household takes part in, at the dwelling's Place.
- **Promote treats an organization like a place.** Matching reads the name and the type ([`matching-model.md`](matching-model.md)). An unnamed household merges through its members: two shared members place it, one only offers it, and a type conflict stops it.

## 9.2 The membership window

An organization's event reaches a member's Timeline through the membership's window. The rule leans toward showing an event; a researcher narrows a window with Reconciliation Claims on the membership's dates.

- **The window** is the membership's dating (`valuecompare.DatingOf`), each date read at its widest. A side the dating leaves open takes the person's birth (low) or death (high), and stays open without one. An undated membership spans the person's life.
- **An event passes** when the organization takes part in it and its dating overlaps any of the person's windows in that organization. An undated event always passes and goes to the undated group.
- **It shows once.** An event the person also took part in keeps their roles. The row names each organization it came through ("via") and lists the other members whose windows overlap the event.
- **It is derived when the page is read,** never stored as if a record said it, and is the same for every organization type (`core/database/persondetail` `membershipWindow`, `orgEvents`).

John, born 1895, died 1970, an Air Force member with no dates: WWI and WWII show, and an Air Force event in 1990 does not. With `start_date` 1917 and `end_date` 1919, only WWI shows. A child born in 1905 and a household member as of 1911 sees the household's 1911 residence, not its 1901 one.

## 9.3 Households

A household is an organization of type `household`: the people under one roof. It is not a family; family is kinship.

- **Type exceptions live in one registry.** An exception is an entry in `core/database/persondetail` `orgTypes`, keyed by the product's `organization_type` term; every other type, a researcher's own included, gets the simple rule. The engine sends each row's block (`AffiliationBlock`), and no view checks a type. `household`'s entry puts its rows in a Households block on Vitals; the blocks' layout is in [`macos-client-patterns.md`](macos-client-patterns.md).
- **Its name is a research label.** "The Smith household" is the handle's label (§6), never a cited `organization_name`.
- **A person's own residence stays theirs.** Promote does not claim it onto a household's residence, and the Timeline lists both.
- **A census household** is a household, a membership per person (role `member`, `as_of` the census day), and a `residence` event the household takes part in at the dwelling's Place. There is no census event type and no seeded household role (head, wife, son): who is whose child is kinship.
- **Boundaries are the researcher's call.** Living alone needs no household. A household that moves stays one household with a new residence event; a person who leaves ends a membership and starts another.
```

### Existing sections

STEP-1, in `docs/conclusion-layer-data-model.md`, so the file agrees with §9:

| Where | Today | Becomes |
| --- | --- | --- |
| §6 Rules, the bullet starting "Primary kinds" | "Primary kinds (`person`, `event`, `place`) may be created" | "Primary kinds (`person`, `event`, `place`, `organization`) may be created" |
| §6 Rules, the bullet starting "`label` is" | "`label` is an optional researcher working identifier (for example `Mother of James`)." | "`label` is the handle's research label, an optional researcher working identifier (for example `Mother of James`)." |
| `# 9. Canonical merge`, after its last paragraph, which ends "an accepted claim wins over a provisional or rejected one." | — | A new paragraph: "When handle merge is built, it has a control for which research label survives (user, 2026-11-28)." |

### Renumber

STEP-1, in `docs/conclusion-layer-data-model.md`:

| Heading today | Becomes |
| --- | --- |
| `# 9. Canonical merge` | `# 10. Canonical merge` |
| `# 10. Schema and application invariants` | `# 11. Schema and application invariants` |
| `# 11. Claims scope note` | `# 12. Claims scope note` |
| `# 12. Cross-layer examples` | `# 13. Cross-layer examples` |
| `## 12.1` – `## 12.5` | `## 13.1` – `## 13.5`, titles unchanged |
| `# 13. Open schema questions` | `# 14. Open schema questions` |
| `# 14. Documentation ownership` | `# 15. Documentation ownership` |

Line 432 "is §13 item 5." becomes "is §14 item 5.". In `docs/data-model-source-interpretation-conclusion.md:230`, the target `conclusion-layer-data-model.md#12-cross-layer-examples` becomes `conclusion-layer-data-model.md#13-cross-layer-examples`.

### Decisions note

STEP-2. Write `docs/deployment-plan/archive/spike-17/README.md` *(new)* with this text:

```markdown
# Spike 17 — Organizations and households

**Done** (closed YYYY-MM-DD). Organizations became a fourth Conclusion kind, households first: a researcher records memberships, an organization's events reach a member's Timeline, and households have their own block on the Person page. Every Conclusion handle can carry a research label. The household line ("Also in this household") was dropped. Live models: [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) §9 and §6, [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`matching-model.md`](../../../matching-model.md), [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`promote-graph-alignment.md`](../../../promote-graph-alignment.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`macos-client.mdc`](../../../../.cursor/rules/macos-client.mdc).

## Decisions

- **Kinds are data.** The engine has one declared kind list (`vocabkey.PrimaryKinds`); each layer that varies by kind reads one table keyed by kind, held to the list by a guard test. No layer switches on person, event and place.
- **Swift draws kinds from descriptors.** One descriptor per primary kind and per bridge kind carries its copy and wiring. A kind's colors are a `PVKindColorSet` keyed by type key; the engine sends no color, and an unknown type key draws neutral, never person.
- **The engine owns the title rule.** A handle is titled by its kind's title Property, else its research label, else its ref; each summary sends its title source, and Swift draws it.
- **Four kind colors are one set,** distinct in light and dark and under three color-vision deficiencies. The values are checked once when chosen; no test keeps them.
- **A bridge borrows its ends' colors.** Its card is neutral, and each spoke takes the ink of the card it leaves.
- **Organizations are a fourth kind,** with no structure yet; the model is `conclusion-layer-data-model.md` §9. The membership window is derived on read and the same for every type; type exceptions are registry entries, and no view checks a type.
- **A research label is one audited write for every kind,** edited from the Conclusion page header and offered at Promote on a row with neither its kind's title Property nor a label. The app says "research label".
- **A research label and a card label are separate inputs.** The Conclusion side titles an Event by recorded name, research label, generated title, then ref; the Evidence graph's order is unchanged.
- **Search ranks without word rarity;** BM25 is gone, and the order is `rankKey`'s (`add-searchable-kind`).
- **Seed changes reach new catalogs only,** each with a one-off script for the dogfood project. The `census` event type left the seed; `occupation` steers a job to a membership in the employer.

## Refused

A "passes to members" flag on event types. Census household roles. The household line: a household row listing the other members whose windows overlap (dropped by the user, 2026-12-07).

## Leftovers

| Item | Home |
| --- | --- |
| Search and delete impact titling an Event outside the rule | [`event-titles-review.md`](../../../ideas/event-titles-review.md) "Two builders" |
| A review of the whole event title rule | Already in [`event-titles-review.md`](../../../ideas/event-titles-review.md) |
| Organization structure, members on the Organization page, institutions, household entry shortcuts, entering Reconciliation Claims, life bounds, `place_type` and `address` | Already in [`organizations-later.md`](../../../ideas/organizations-later.md) |
| A long title cut off in a card footer | Already in [`evidence-entry-on-cards.md`](../../../ideas/evidence-entry-on-cards.md) |
| Timing tests that fail on one noisy sample | Already in [`performance-tests.md`](../../../ideas/performance-tests.md) |
| Dropped by the user: a 5,000-member organization over its Promote budget, ten times the map's Scale (2026-12-03); an alternate-name match line in search, searchable place types (2026-12-04) | Dropped (user, dates given) |
| Dropped: the failed-fields notice, moot once colors left the wire; composer-namespaced strings the graph reads; `BridgeKindDescriptor` naming the composer's `Piece`; a `TestCraftedLifeOwners` timeout under parallel load; code, comment and test nits | Not worth a PR; no behavior change (2026-12-07) |
```

**Drop phrases** (T-5 greps each in the note with `rg -F`): `5,000-member`, `alternate-name match line`, `searchable place types`, `failed-fields notice`, `composer-namespaced strings`, `TestCraftedLifeOwners`, `test nits`, `household line`.

### Leftovers

**Re-home** (STEP-3). In `docs/ideas/event-titles-review.md` § Questions for the review, replace the bullet that starts "- **Two builders.**" with:

```markdown
- **Two builders, and two readers outside the rule.** The graph (`core/database/grapheventtitles`) and the summary (`core/database/conclusionsummaries` `eventTitle`) fill `eventtitle.Parts` apart; the card label (row 6) exists on the graph only. `core/database/searchindex/handles.go` spells each rule's English again, and its `eventMatchTitle` `default` branch puts a ref-titled Event's full ref in the hit's title, where every other kind leaves it empty for `DisplayTitle`. `core/database/deleteimpact/projectors.go` `projectCanonicalEntity` titles every handle by its research label, else its ref, so the location title of an unlabelled Event is its ref, not its generated title, and a named but unlabelled Person's is its ref too; Swift's delete-impact lines draw the summary instead (`PVDeleteImpact`). Can one builder and one template set serve all of them? (S17-19 review for the two readers.)
```

Key for T-4: `Two builders, and two readers outside the rule`.

`docs/ideas/README.md:49`: insert `; two readers that title an Event outside the rule` just before ` (user, 2026-12-06)`.

**Already homed** (no action): S17-16 UX-2 (`evidence-entry-on-cards.md` §3b Footer), S17-07's and S17-19's timing flakes (`performance-tests.md`), S17-12's title rounds (`event-titles-review.md`).

**Already settled** (no action): S17-14 UX-1b (rejected in its round 2), S17-17 M-9 (fixed in that plan's round 2), S17-07 PRF-1 at Scale (fixed by F-5).

### Retarget

"Link L → X" is the Markdown link with label L and target X. Each row changes only that text.

| File:line | Today | Becomes |
| --- | --- | --- |
| `docs/ideas/organizations-later.md:3` | "What ships is in " + link "`spike-17/organizations.md`" → `../deployment-plan/spike-17/organizations.md` + " and " + link "`spike-17/working-labels.md`" → `../deployment-plan/spike-17/working-labels.md` + "." | "What shipped is in " + link "`conclusion-layer-data-model.md`" → `../conclusion-layer-data-model.md#9-organizations-and-households` + " and the Spike 17 " + link "decisions" → `../deployment-plan/archive/spike-17/README.md#decisions` + "." |
| `docs/ideas/properties-and-terms.md:31` | "See " + link "`spike-17/organizations.md`" → `../deployment-plan/spike-17/organizations.md#vocabulary-changes-that-ride-along` + "." | "See `occupation` in " + link "`seeded-vocabulary.md`" → `../seeded-vocabulary.md` + " §3.2." |
| `docs/deployment-plan/README.md:53` | The Spike 17 paragraph, two links | Removed; STEP-5 |
| `docs/deployment-plan/spike-18/deployment-plan.md:387` | "**Spike 17 is open beside this one** (" + link "map" → `../spike-17/deployment-plan.md` + "). Overlapping PRs, ordered in both maps:" | "**Spike 17 ran beside this one** (" + link "decisions" → `../archive/spike-17/README.md#decisions` + "); these overlaps were ordered while both were open:" — the four bullets after it stay |
| `docs/deployment-plan/spike-18/prs/S18-22-promote-keeps-rankings.md:9` | "**Blocks:** S17-07 (waits on this PR, " + link "Spike 17 map" → `../../spike-17/deployment-plan.md` + ")" | "**Blocks:** S17-07 (waits on this PR; S17-07 landed in #1127)" |

### Index text

§ Completed in `docs/deployment-plan/README.md` gets, as its first row, above Spike 15; the other rows keep their order:

```markdown
| [Spike 17](archive/spike-17/) | Organizations are a fourth Conclusion kind: memberships, a membership window onto the Timeline, households in their own block. Kinds are data in Go and Swift; four colorblind-safe kind colors; research labels on every handle. |
```

## 7. Steps

**STEP-1 — Graduate the organization model**
Files: `docs/conclusion-layer-data-model.md`, `docs/data-model-source-interpretation-conclusion.md`.
Do: §6 Domain section, §6 Existing sections, then §6 Renumber (D-1, D-2).
Check: T-3; `python3 scripts/check-plan-docs.py --links docs/conclusion-layer-data-model.md docs/data-model-source-interpretation-conclusion.md` exits 0.

**STEP-2 — Write the decisions note**
Files: `docs/deployment-plan/archive/spike-17/README.md` *(new)*. Skill: `archive-docs`.
Do: §6 Decisions note (D-3).
Check: T-6's `ls` and `wc` lines; `python3 scripts/check-plan-docs.py --links docs/deployment-plan/archive/spike-17/README.md` exits 0.

**STEP-3 — Ideas files**
Files: `docs/ideas/event-titles-review.md`, `docs/ideas/README.md`, `docs/ideas/organizations-later.md`, `docs/ideas/properties-and-terms.md`.
Do: §6 Leftovers Re-home and the README insert (D-4); the two `docs/ideas/` rows of §6 Retarget.
Check: T-4.

**STEP-4 — Retarget the Spike 18 links**
Files: `docs/deployment-plan/spike-18/deployment-plan.md`, `docs/deployment-plan/spike-18/prs/S18-22-promote-keeps-rankings.md`.
Do: their §6 Retarget rows (D-5).
Check: T-2.

**STEP-5 — The deployment-plan index**
Files: `docs/deployment-plan/README.md`.
Do: delete the Spike 17 paragraph of § Current with the blank line after it; add §6 Index text (D-6).
Check: T-7.

**STEP-6 — Delete the spike folder's contents**
Files: `docs/deployment-plan/spike-17/`.
Do: `git rm -r` everything in it except `prs/S17-99-close-spike-17.md` and `prs/S17-99-close-spike-17.review.md`. Commit STEP-1 to STEP-6 (D-7) with a body in the shape of `659bd0d1f`'s: the archive keeps only the note; the organization model moved to `conclusion-layer-data-model.md` §9; what is deleted; where the follow-ups went.
Check: T-6's `find` line.

**STEP-7 — Sweep**
Files: none, unless the sweep finds a miss.
Do: run T-1 and T-2, which leave out `docs/deployment-plan/spike-17/` (this plan and its log still link the deleted map; `ship-pr` step 2 removes them and reruns T-1). Run T-8.
Check: all pass. A miss D-5 decides is fixed in its own commit; otherwise stop (§11). `ship-pr` step 2 makes the last commit (D-7).

Commits: as D-7 says, which replaces one per behavior here. T-3 to T-7 run on the working tree; T-1 reads git, so it runs only at STEP-7, after the STEP-6 commit. The subject is one full imperative sentence ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | The comparison block of `archive-docs` "Retarget", then `grep -v '^docs/deployment-plan/spike-17/'` on its output | Prints nothing | AC-3.1, D-5 |
| T-2 | Script | `rg --hidden -n '\]\([^)]*spike-17/' --glob '!.git/**' --glob '!docs/deployment-plan/spike-17/**' --glob '!docs/deployment-plan/archive/spike-17/**' .` | Every hit's target contains `archive/spike-17` | AC-3.2 |
| T-3 | Script | `grep -n '^#' docs/conclusion-layer-data-model.md`; `rg -c -F '#13-cross-layer-examples' docs/data-model-source-interpretation-conclusion.md`; `rg -F -c '§14 item 5' docs/conclusion-layer-data-model.md` | AC-2.1's headings in order, 9 – 15 with no repeat; 1; 1 | AC-2.1, AC-2.2, D-1, D-2 |
| T-4 | Script | `rg -F -c 'Two builders, and two readers outside the rule' docs/ideas/event-titles-review.md`; `rg -F -c '**Two builders.**' docs/ideas/event-titles-review.md`; `rg -F -c 'two readers that title an Event outside the rule' docs/ideas/README.md` | 1; 0; 1 | AC-4.1, D-4 |
| T-5 | Script | `rg -F` each §6 Drop phrase in the note | Each found | AC-4.2, D-4 |
| T-6 | Script | `ls docs/deployment-plan/archive/spike-17/`; `wc -l` and `grep '^## '` on the note; after STEP-6, `find docs/deployment-plan/spike-17 -type f` | `README.md` only; 30 – 80 lines; Decisions, Refused, Leftovers; only this plan and its review log | AC-1.1, AC-1.2, AC-1.4, D-3 |
| T-7 | Script | `sed -n '/^## Current/,/^## Completed/p' docs/deployment-plan/README.md`, and the first two rows under `## Completed` | No "Spike 17" in Current; "Spike 18 — Odds and ends" found; first Completed row Spike 17, second Spike 15 | AC-1.3, D-6 |
| T-8 | Script | `scripts/check-pr.sh` | D-8 | D-8 |

Must stay green: everything `scripts/check-pr.sh` runs (D-8). Most likely to break: plan-docs link checks on the renumbered domain doc.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or check line for each
- [ ] Every T-# in §8 passes
- [ ] Gate per D-8: check-pr.sh PASS on macOS, or every step but xcode-test and swift-warnings elsewhere plus CI's macOS job green
- [ ] No Out line was implemented; no file outside §6 was changed
- [ ] Sweep: T-1 and T-2 at STEP-7; `rg -n 'conclusion-layer-data-model.{0,6}§ ?(9|1[0-4])\b|conclusion-layer-data-model\.md#(9|1[0-4])-' .agents docs core macos` shows no reference left on an old number; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Version bump: none
- [ ] Domain section, Renumber, note, Re-home, README insert, Retarget rows and Index text applied as §6 says
- [ ] This plan and its review log left in place for ship-pr step 2; no Landed note, no completed.md paragraph, no map status change (archive-docs)
- [ ] PR description: what shipped, AC evidence, deviations, the drop list, and that no bar pass ran
```

## 10. Manual check

1. Open `docs/deployment-plan/README.md` on the branch in GitHub's file view. Spike 17 is the first Completed row, and its link opens the decisions note.
2. In the note, open each Live models link and each Leftovers link. Each opens.
3. Open `docs/ideas/organizations-later.md` and follow both links on line 3. The first opens `conclusion-layer-data-model.md` at "9. Organizations and households"; the second opens the note's Decisions.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A link into `spike-17/` added on `main` after the planning base | T-1 and T-2 run on the branch, not on this plan's list |
| A reference to `conclusion-layer-data-model.md` §9 – §14 added after the planning base | The DoD sweep line |

**Stop and report if:**

- Any PR-map row other than S17-99 is not `Landed …` or `Descoped …` on the branch's base.
- A "Text today" cell of §6 Retarget, a heading in §6 Renumber, or line 432's "§13 item 5" does not match its file at the base.
- `conclusion-layer-data-model.md` already has a section titled "Organizations and households".
- A §9.2 or §9.3 bullet contradicts the doc comment of `membershipWindow` (`window.go`), `PersonEvents` or `orgEvents` (`timeline.go`), or `orgTypes` (`organizationtypes.go`) at the base: name the sentence and the comment.
- T-1 shows a broken link §6 Retarget does not cover and D-5 does not decide.
- The Re-home item is fixed in code at the branch's base: skip it and list it in the PR body.

## 12. Open questions

None.

## 13. PR

**Title:** S17-99 — Close Spike 17 as a decisions note
**Body:** objective in one sentence; what shipped against each US; AC evidence (T-1 – T-8 output); deviations; the drop list; "No bar pass"; `Plan: docs/deployment-plan/spike-17/prs/S17-99-close-spike-17.md (deleted in this PR)`.
