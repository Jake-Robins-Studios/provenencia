# S15-75 — The shared date form's copy moves to `L10n.Dates`

**Status:** Draft
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every string keeps its English value, so every view looks the same)
**Board:** —
**Depends on:** — (split out of S15-42, landed [#1052](https://github.com/Jake-Robins-Studios/provenencia/pull/1052))
**Blocks:** —
**Branch:** `s15-75-date-form-strings`
**Version bump:** none — a preparatory refactor with no change a researcher can see, no wire and no catalog change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** map scope entry [S15-75](../deployment-plan.md#s15-75--the-shared-date-forms-copy-moves-to-l10ndates); [`docs/macos-client-patterns.md`](../../../macos-client-patterns.md) § Localization; the S15-42 plan's Out row ([`S15-42-source-date-marks.md`](S15-42-source-date-marks.md))
**Planned:** 2026-11-30 against `main` @ `d49f96c`
**Review:** — (not reviewed yet)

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

The shared date form (`DateValueEditorForm`, drawn in the Source date dialog, the Add and Copy Source sheets and the composer's date value) reads its 63 strings from `L10n.Sources`, under `sources.page.date…` keys, because the Source page was its first host. They move to `L10n.Dates`, beside the date's display and row strings, under `dates.form.…` keys. No English value or translator comment changes.

**Why now.** Structural debt recorded 2026-11-17 (S15-03's Out row) and split out of S15-42 by the user (2026-11-30). A later date-form change adds its keys in the right place instead of growing `L10n.Sources`.

**What stays.** Every English value and comment. The Source date dialog's own `sourceDate*` copy stays in `L10n.Sources`. The form's accessibility identifiers stay as they are.

## 2. User stories

**US-1.** As a researcher, when I open any date form after this PR, I see exactly the words I saw before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The catalog at the planning base and after this PR | Every `sources.page.date<X>` entry is now `dates.form.<x>` with an identical entry (value, comment, extraction state); no `sources.page.date` key is left; the catalog has the same number of keys |
| AC-1.2 | The Source date dialog, a range with Earliest and Latest, Show advanced open | Kind, Point / Range, the qualifier, Earliest / not before, Latest / not after, Year, Month (January … December), Day, the time parts, Time zone, Calendar, Phrase read as before |
| AC-1.3 | A range whose Latest is before its Earliest, and Year `0` | "The latest bound falls before the earliest bound. The date has to sit inside the window." and "Enter a year between 1 and 9999." read as before |

**US-2.** As a contributor, I find the date form's copy under `L10n.Dates`, not under the Source page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `rg 'L10n\.Sources\.date[A-Z]' macos` | No hit |
| AC-2.2 | `L10n.Dates` | Holds `form*` members (D-1) after its `row*` members; `L10n.Sources` has no `date*` member left; its `sourceDate*` members are unchanged |

## 3. Scope

| In | Covered by |
| --- | --- |
| The 63 `L10n.Sources.date*` members move to `L10n.Dates` as `form*` (D-1, D-2) | STEP-1, AC-2.2 |
| The 63 catalog entries are renamed in place to `dates.form.…` (D-3) | STEP-2, AC-1.1 |
| Every call site and test moves to the new names | STEP-3, AC-2.1 |

| Out | Home |
| --- | --- |
| Any change to an English value or a translator comment | not planned (map scope entry: "Any copy change") |
| `DateValueEditorForm.accessibilityIdentifierPrefix`'s default `"sources.page.date"` | not planned: an identifier, not copy; every app host passes its own prefix, and `DateValueEditorFormLayoutTests` relies on the default |
| The Source date dialog's `sourceDate*` copy | stays in `L10n.Sources` (map scope entry) |
| Older plans and ship logs under `docs/deployment-plan/` that name `L10n.Sources.date*` | not planned: they record what was true when written |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Form copy | `macos/App/Platform/L10n.swift` `enum L10n.Sources`, lines 6529–6894, `dateKindLabel` … `dateMillisecondOutOfRange` | 63 `static let` resources, all `LocalizedStringResource`, none a function; keys `sources.page.<name>` except the 17 month and calendar options, keyed `sources.page.dateMonth.<x>` and `sources.page.dateCalendar.<x>`. They belong to the shared form, not the Source page |
| Dates nest | `macos/App/Platform/L10n.swift` `enum L10n.Dates`, lines 2802–2985 | `display*` (`dates.display.*`) and `row*` (`dates.row.*`) members; ends with `rowWithPhrase` |
| Catalog | `macos/App/Resources/Localizable.xcstrings` | English only; the 63 entries sit together, keys not sorted; the file is exactly `json.dumps(data, indent=2, ensure_ascii=False) + "\n"` |
| Form | `macos/App/Features/Dates/DateValueEditorForm.swift` `DateValueEditorForm`, `DateValueSelectOptions` | Reads the form's labels, options, prompts and hints from `L10n.Sources.date*` |
| Draft | `macos/App/Platform/DateValueDraft.swift` `DateValueDraft` | Range-order, out-of-range and unsavable messages from `L10n.Sources.date*` (15 uses) |
| Tests | `macos/ProvenenciaTests/DateValueDraftTests.swift`, `DateValueSelectTests.swift`, `SourcesModelTests.swift` (line 350) | Compare with `L10n.string(L10n.Sources.date*)` (19 uses) |
| Lint | `scripts/check-localizable-xcstrings.py` | Fails on an app key missing from the catalog; does not fail on a catalog key no code uses |

Every reference to the 63 members is qualified `L10n.Sources.<name>`: no implicit-member or alias use (checked with `rg` over `macos` at the planning base).

**Precedent.** No earlier PR moved a namespace. The naming copies `L10n.Dates`' own areas: `display*` ↔ `dates.display.*`, `row*` ↔ `dates.row.*`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Swift names swap the `date` prefix for `form`: `dateKindLabel` → `formKindLabel`, `dateMonthJanuary` → `formMonthJanuary`, `dateUnsavableZone` → `formUnsavableZone` | `L10n.Dates` names each area by prefix (`display*`, `row*`) | Keeping `date*` (`L10n.Dates.dateYear` stutters); a nested `enum Form` (no other `L10n` area nests) |
| D-2 | The 63 members go at the end of `enum L10n.Dates`, after `rowWithPhrase`, in today's order, with today's `defaultValue` and `comment` | No copy change; one block reads as one area | Interleaving by topic — a reorder nobody asked for |
| D-3 | Keys: `sources.page.date` is replaced with `dates.form.` and the next letter lowercased: `sources.page.dateKindLabel` → `dates.form.kindLabel`, `sources.page.dateMonth.january` → `dates.form.month.january`. Catalog entries are renamed in place (same position, same entry) by a throwaway script that is not committed | One mechanical rule, so the review checks the rule, not 63 rows; in-place keeps the catalog diff to the key lines | Editing 63 entries by hand; sorting the catalog |
| D-4 | No new Swift test. The existing tests move to the new names; AC-1.1 is checked by the STEP-2 script against the planning base | Tests compare through `L10n.string` ([`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)), so a test cannot tell a moved key from a lost one; the catalog comparison can | A test pinning English values — the skill forbids it |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `L10n.Dates.form*` *(new)*, 63 members | key | `L10n.Sources.date*` (moved, not copied) | It is the same set, renamed per D-1 |
| `dates.form.*` *(new)*, 63 catalog keys | key | `sources.page.date*` (renamed in place) | D-3 |

**Builds on.** `L10n.Dates` and its area-prefix naming; `add-localized-string`.
**Deletes.** The 63 `L10n.Sources.date*` members and the 63 `sources.page.date*` catalog keys (renamed, so none is left behind).
**Next adds.** A new date-form string goes in `L10n.Dates` as `form*` with a `dates.form.*` key. S16-84 touches no date-form string.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — no write, list or loop changes.

### Edges

None — no rule, comparison or algorithm changes. The one mechanical rule (D-3) is run over all 63 keys by the STEP-2 check.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no wire change.

### macOS

None — no view changes; only the names the views read.

### Strings

Moved, values unchanged: the 63 members in `L10n.swift` lines 6529–6894, by D-1 and D-3. Added: none. Removed: none.

## 7. Steps

**STEP-1 — Move the members**
Files: `macos/App/Platform/L10n.swift`. Skill: `add-localized-string`.
Do: cut lines 6529–6894 (the blank lines between the 63 members included) out of `enum L10n.Sources` and paste them at the end of `enum L10n.Dates`, after `rowWithPhrase`'s closing brace (line 2984). Leave exactly one blank line at each seam: between `sourceDeletedNotice` and `artifactsCount`, and between `rowWithPhrase` and `formKindLabel`. In the pasted block only: rename each member per D-1 and each key per D-3. Leave every `defaultValue` and `comment` as it is.
Check: `awk '/^    enum Dates \{/,/^    enum NameValue \{/' macos/App/Platform/L10n.swift | grep -c 'static let form'` prints 63 (0 at the base); `awk '/^    enum Sources \{/,/^    enum Metadata \{/' macos/App/Platform/L10n.swift | grep -c 'static let date[A-Z]'` prints 0 (63 at the base); `rg '"sources\.page\.date' macos/App/Platform/L10n.swift` has no hit; `rg 'static let sourceDate' macos/App/Platform/L10n.swift` still lists the 14 `sourceDate*` resources.

**STEP-2 — Rename the catalog keys**
Files: `macos/App/Resources/Localizable.xcstrings`.
Do: run this once (not committed); it renames each key per D-3 and keeps every entry in place:

```bash
python3 - <<'EOF'
import json
path = "macos/App/Resources/Localizable.xcstrings"
data = json.load(open(path))
def new_key(k):
    if not k.startswith("sources.page.date"):
        return k
    rest = k[len("sources.page.date"):]
    return "dates.form." + rest[0].lower() + rest[1:]
data["strings"] = {new_key(k): v for k, v in data["strings"].items()}
open(path, "w").write(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
EOF
```
Check: `git diff --stat` shows only key lines changed (126 lines in the catalog); this prints `ok 63`:

```bash
python3 - <<'EOF'
import json, subprocess
path = "macos/App/Resources/Localizable.xcstrings"
old = json.loads(subprocess.check_output(["git", "show", f"d49f96c:{path}"]))["strings"]
new = json.load(open(path))["strings"]
moved = [k for k in old if k.startswith("sources.page.date")]
for k in moved:
    rest = k[len("sources.page.date"):]
    assert new["dates.form." + rest[0].lower() + rest[1:]] == old[k], k
assert not [k for k in new if k.startswith("sources.page.date")]
assert len(new) == len(old)
print("ok", len(moved))
EOF
```

**STEP-3 — Move the call sites and tests**
Files: `macos/App/Features/Dates/DateValueEditorForm.swift`, `macos/App/Platform/DateValueDraft.swift`, `macos/ProvenenciaTests/DateValueDraftTests.swift`, `macos/ProvenenciaTests/DateValueSelectTests.swift`, `macos/ProvenenciaTests/SourcesModelTests.swift`.
Do: replace `L10n.Sources.date<X>` with `L10n.Dates.form<X>` in these five files, with one command that runs on macOS and Linux alike:

```bash
perl -pi -e 's/L10n\.Sources\.date(?=[A-Z])/L10n.Dates.form/g' macos/App/Features/Dates/DateValueEditorForm.swift macos/App/Platform/DateValueDraft.swift macos/ProvenenciaTests/DateValueDraftTests.swift macos/ProvenenciaTests/DateValueSelectTests.swift macos/ProvenenciaTests/SourcesModelTests.swift
```

Nothing else in them changes.
Check: `rg 'L10n\.Sources\.date[A-Z]' macos` has no hit; `python3 scripts/check-localizable-xcstrings.py` passes; `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-4 — Docs**
Files: `docs/deployment-plan/spike-15/completed.md`, `docs/deployment-plan/spike-15/deployment-plan.md` (map row), this plan (status).
Do: the map row's Status cell (`deployment-plan.md` line 162, last cell) becomes `Landed #N`; its Plan cell already links this plan. `completed.md` gets a paragraph at the top (newest first): "**S15-75 — The shared date form's copy moves to `L10n.Dates`** ([#N](https://github.com/Jake-Robins-Studios/provenencia/pull/N)). Nothing changes in the app. The date form's 63 strings moved from `L10n.Sources.date*` (`sources.page.date…`) to `L10n.Dates.form*` (`dates.form.…`), with no copy change." This plan: Status `Landed in #N (date)` and a Landed note.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-75-date-form-strings.md` prints `0 error(s), 0 warning(s)`.

Commits: one for the move (STEP-1 to STEP-3, which only builds together), subject "Move the date form's copy from the Source page's strings to the dates' strings."; one for the docs. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | STEP-2 check | Catalog at `d49f96c` → after: 63 entries renamed per D-3, each identical; no old key; same key count | AC-1.1, D-3 |
| T-2 | Swift | `macos/ProvenenciaTests/DateValueDraftTests.swift` (every test naming a moved member) | Unchanged cases, now through `L10n.Dates.form*` → pass | AC-1.3, AC-2.1 |
| T-3 | Swift | `macos/ProvenenciaTests/DateValueSelectTests.swift` | Month and calendar option labels through `L10n.Dates.form*` → pass | AC-1.2, AC-2.1 |
| T-4 | Swift | `macos/ProvenenciaTests/SourcesModelTests.swift` (line 350) | The incomplete date's error through `L10n.Dates.formUnsavableZone` → pass | AC-2.1 |
| T-5 | Script | `scripts/check-localizable-xcstrings.py` | Every app key is in the catalog → pass | AC-1.1, AC-2.2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: the Xcode build (a missed call site) and `check-localizable-xcstrings.py` (a key renamed in one file only).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name (`L10n.Sources.date`, `sources.page.date` as a catalog key) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — n/a, no brief
- [ ] Version bump as the header says — none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — n/a
- [ ] Domain doc updated if a rule in docs/*.md changed — none changes
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a Source. On its page, open the Published date dialog. Choose Range, then About, then Show advanced. See Kind, Point / Range, the qualifier options, Earliest / not before, Latest / not after, Year, Month, Day, the time parts, Time zone with its prompt, Calendar and Phrase, worded as before.
2. Type Year `0`; see "Enter a year between 1 and 9999." Make Latest earlier than Earliest; see "The latest bound falls before the earliest bound. The date has to sit inside the window."
3. Open Add Source and Copy Source; their date block reads the same.
4. In the composer, add a date value; its form reads the same.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A key renamed in Swift but not in the catalog shows its raw key | `check-localizable-xcstrings.py` (T-5) fails on it |
| A catalog entry left under its old key is never caught (the lint does not see unused keys) | The STEP-2 check fails on any `sources.page.date` key |
| The catalog rewrite reformats the file | STEP-2's `git diff --stat` shows only the 126 key lines |

**Stop and report if:**

- `L10n.Sources` holds a `date*` member other than the 63 of §4, or a `L10n.Dates.form*` member already exists.
- `rg` finds a use of one of the 63 members that is not written `L10n.Sources.<name>`.
- The rewritten catalog differs from the original in anything but the 63 keys (STEP-2's diff is larger than 126 lines).
- `check-localizable-xcstrings.py` or the Xcode build needs a change outside the five STEP-3 files.

## 12. Open questions

None.

## 13. PR

**Title:** S15-75 — The shared date form's copy moves to `L10n.Dates`
**Body:** objective in one sentence; the 63 members and keys moved per D-1 and D-3 with no copy change; the STEP-2 check output; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-75-date-form-strings.md`.
