# S15-75 — The shared date form's copy moves to `L10n.Dates`

**Status:** Landed in #1055 (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every string keeps its English value, so every view looks the same)
**Board:** —
**Depends on:** — (split out of S15-42, landed [#1052](https://github.com/Jake-Robins-Studios/provenencia/pull/1052))
**Blocks:** —
**Branch:** `s15-75-date-form-strings`
**Version bump:** patch, 0.60.0 → **0.60.1** (or the next patch after `main`'s `VERSION` when you rebase): on a Mac whose language is not English, the Month picker now names the months in that language, as the date rows already do; `VERSION`, `core/version.go` and every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj` ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** map scope entry [S15-75](../deployment-plan.md#s15-75--the-shared-date-forms-copy-moves-to-l10ndates); [`docs/macos-client-patterns.md`](../../../macos-client-patterns.md) § Localization; the S15-42 plan's Out row ([`S15-42-source-date-marks.md`](S15-42-source-date-marks.md))
**Planned:** 2026-11-30 against `main` @ `d49f96c`
**Review:** [`S15-75-date-form-strings.review.md`](S15-75-date-form-strings.review.md) — Fits with changes — Ready with changes, two rounds; nothing open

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

**Landed.** One difference from the plan: `DateValueTranscriptionMatch.validated(year:month:day:)` keeps its own Gregorian `Calendar` (it validates a date; it is not a month lookup), so the STEP-4 `rg` for `Calendar(identifier: .gregorian)` has that one hit.

## 1. Objective

The shared date form (`DateValueEditorForm`, drawn in the Source date dialog, the Add and Copy Source sheets and the composer's date value) reads its 63 strings from `L10n.Sources`, under `sources.page.date…` keys, because the Source page was its first host. 51 of them move to `L10n.Dates`, beside the date's display and row strings, under `dates.form.…` keys, with no English value or translator comment changed. The other 12 are the month names January … December: they go, and the Month picker takes its names from Foundation's Gregorian calendar, as the date rows (`DateRowDisplay`) and the transcription match already do (user, 2026-11-30).

**Why now.** Structural debt recorded 2026-11-17 (S15-03's Out row) and split out of S15-42 by the user (2026-11-30). A later date-form change adds its keys in the right place instead of growing `L10n.Sources`.

**What stays.** What §3 Out lists. In English every view reads as before.

## 2. User stories

**US-1.** As a researcher, when I open any date form after this PR, I see exactly the words I saw before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The catalog at the planning base and after this PR | Each of the 51 kept `sources.page.date<X>` entries is now `dates.form.<x>` with an identical entry (value, comment, extraction state); the 12 `sources.page.dateMonth.january` … `.december` entries are gone; no `sources.page.date` key is left; the catalog has 12 keys fewer |
| AC-1.2 | The Source date dialog, a range with Earliest and Latest, Show advanced open | Kind, Point / Range, the qualifier, Earliest / not before, Latest / not after, Year, Month (— then January … December), Day, the time parts, Time zone, Calendar, Phrase read as before |
| AC-1.3 | A range whose Latest is before its Earliest, and Year `0` | "The latest bound falls before the earliest bound. The date has to sit inside the window." and "Enter a year between 1 and 9999." read as before |

**US-2.** As a contributor, I find the date form's copy under `L10n.Dates`, not under the Source page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `rg 'L10n\.Sources\.date[A-Z]' macos` | No hit |
| AC-2.2 | `L10n.Dates` | Holds 51 `form*` members (D-1) after its `row*` members; `L10n.Sources` has no `date*` member left; its `sourceDate*` members are unchanged |

**US-3.** As a researcher whose Mac is set to French, the Month picker names the months in French, as the date rows do.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `DateValueSelectOptions.months(locale: Locale(identifier: "en_US"))` | Values `""`, `"1"` … `"12"`; labels "—", "January" … "December" |
| AC-3.2 | `DateValueSelectOptions.months(locale: Locale(identifier: "fr_FR"))` | Label 1 is "janvier", label 12 "décembre"; label 0 is still `L10n.Dates.formMonthNone` |

## 3. Scope

| In | Covered by |
| --- | --- |
| 51 `L10n.Sources.date*` members move to `L10n.Dates` as `form*` (D-1, D-2); the 12 month resources are deleted | STEP-1, AC-2.2 |
| The 51 catalog entries are renamed in place to `dates.form.…` (D-3); the 12 month entries are deleted | STEP-2, AC-1.1 |
| Every call site and test moves to the new names | STEP-3, AC-2.1 |
| One month-name lookup, `DateValueDisplay.monthNames`, used by the picker, the date rows and the transcription match (D-5) | STEP-4, AC-3.1, AC-3.2, T-7 |
| `DateValueEditorForm.accessibilityIdentifierPrefix` defaults to `"dates.form"` (D-6) | STEP-3 |
| `add-date-value` says where the form's copy lives | STEP-5 |

| Out | Home |
| --- | --- |
| Any change to a kept string's English value or translator comment | not planned (map scope entry: "Any copy change") |
| The calendar names (Gregorian, Julian, French Republican, Hebrew) | stay catalog strings: Foundation has no name for the French Republican calendar |
| `DateValueDisplay.formatSide`'s `DateFormatter` month pattern (`"MMMM"`) | not planned: it formats a whole date by pattern, not a list of names |
| The Source date dialog's `sourceDate*` copy | stays in `L10n.Sources` (map scope entry) |
| Older plans and ship logs under `docs/deployment-plan/` that name `L10n.Sources.date*` | not planned: they record what was true when written |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Form copy | `macos/App/Platform/L10n.swift` `enum L10n.Sources`, lines 6529–6894, `dateKindLabel` … `dateMillisecondOutOfRange` | 63 `static let` resources, all `LocalizedStringResource`, none a function; keys `sources.page.<name>` except the 17 month and calendar options, keyed `sources.page.dateMonth.<x>` and `sources.page.dateCalendar.<x>`. They belong to the shared form, not the Source page |
| Dates nest | `macos/App/Platform/L10n.swift` `enum L10n.Dates`, lines 2802–2985 | `display*` (`dates.display.*`) and `row*` (`dates.row.*`) members; ends with `rowWithPhrase` |
| Catalog | `macos/App/Resources/Localizable.xcstrings` | English only; the 63 entries sit together, keys not sorted; the file is exactly `json.dumps(data, indent=2, ensure_ascii=False) + "\n"` |
| Form | `macos/App/Features/Dates/DateValueEditorForm.swift` `DateValueEditorForm` | Reads the form's labels, prompts and hints from `L10n.Sources.date*`; `accessibilityIdentifierPrefix` defaults to `"sources.page.date"`, a Source-page id, though every app host passes its own (`SourceDateEditor`, `CitationComposerAuthoringBox`) and only `DateValueEditorFormLayoutTests` uses the default, without reading an id |
| Options | same file, `enum DateValueSelectOptions`, `static var months` | Builds "—" plus 12 options from 12 hand-keyed catalog strings, with no locale: a third source of month names beside `DateRowDisplay.civil` (`calendar.shortMonthSymbols`) and `DateValueTranscriptionMatch.monthNumber` (`calendar.monthSymbols`), both `Calendar(identifier: .gregorian)` with `calendar.locale = locale` and `locale: Locale = .autoupdatingCurrent` |
| Draft | `macos/App/Platform/DateValueDraft.swift` `DateValueDraft` | Range-order, out-of-range and unsavable messages from `L10n.Sources.date*` (15 uses) |
| Tests | `macos/ProvenenciaTests/DateValueDraftTests.swift`, `DateValueSelectTests.swift` `monthOptionsAreEmptyPlusOneThroughTwelve`, `SourcesModelTests.swift` (line 350) | Compare with `L10n.string(L10n.Sources.date*)` (19 uses) |
| Skill | `.agents/skills/add-date-value/SKILL.md` § Display (macOS) | Says "Qualifier/range templates live under `L10n.Dates`"; nothing on the form's copy |
| Lint | `scripts/check-localizable-xcstrings.py` | Fails on an app key missing from the catalog; does not fail on a catalog key no code uses |

Every reference to the 63 members is qualified `L10n.Sources.<name>`: no implicit-member or alias use (checked with `rg` over `macos` at the planning base).

**Precedent.** The shared name form's copy already lives in its value type's nest: `L10n.NameValue.formLabel`, `formHint` … keyed `nameValue.form.*`, and `NameValueEditorForm.accessibilityIdentifierPrefix` defaults to `"nameValue"`. Copy that shape. Month names from a locale: `DateRowDisplay.civil`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Swift names swap the `date` prefix for `form`: `dateKindLabel` → `formKindLabel`, `dateMonthNone` → `formMonthNone`, `dateUnsavableZone` → `formUnsavableZone` | As `L10n.NameValue.form*`; `L10n.Dates` names each area by prefix (`display*`, `row*`) | Keeping `date*` (`L10n.Dates.dateYear` stutters); a nested `enum Form` (no other `L10n` area nests) |
| D-2 | The 51 members go at the end of `enum L10n.Dates`, after `rowWithPhrase`, in today's order, with today's `defaultValue` and `comment` | No copy change; one block reads as one area | Interleaving by topic — a reorder nobody asked for |
| D-3 | Keys: `sources.page.date` is replaced with `dates.form.` and the next letter lowercased: `sources.page.dateKindLabel` → `dates.form.kindLabel`, `sources.page.dateMonth.none` → `dates.form.month.none`. Catalog entries are renamed in place (same position, same entry), and the 12 month entries deleted, by a throwaway script that is not committed | One mechanical rule, so the review checks the rule, not 51 rows; in-place keeps the catalog diff to the key lines | Editing 51 entries by hand; sorting the catalog |
| D-4 | No new test for the move. The existing tests move to the new names; AC-1.1 is checked by the STEP-2 script against the planning base | Tests compare through `L10n.string` ([`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md)), so a test cannot tell a moved key from a lost one; the catalog comparison can | A test pinning a catalog string's English value — the skill compares through `L10n.string`. The month labels of T-3 and T-6 come from the calendar, not the catalog, so they are pinned |
| D-5 | One month-name lookup, `DateValueDisplay.monthNames(_:locale:)` (Codebase fit), owns the Gregorian calendar and the default locale `.autoupdatingCurrent`. `DateValueSelectOptions.months` becomes `static func months(locale: Locale = .autoupdatingCurrent)`: `""` labelled `L10n.Dates.formMonthNone`, then `"1"` to `"12"` from `.standalone`. `DateRowDisplay.civil` (`.short`) and `DateValueTranscriptionMatch.monthAlternation` / `monthNumber` (`.full`, `.short`) call it in place of their own `Calendar` (user, 2026-11-30, for the picker) | One place says which calendar and which locale, so the picker matches the rows by construction; the standalone form is the one a list item takes | 12 catalog keys translators redo; a fourth inline `Calendar` copy; `L10n.formattingLocale` — the rows do not use it |
| D-6 | `DateValueEditorForm.accessibilityIdentifierPrefix` defaults to `"dates.form"` | The shared form's own area, as `NameValueEditorForm`'s `"nameValue"`; no host and no test reads the default | Keeping the Source-page id |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `L10n.Dates.form*` *(new)*, 51 members | key | `L10n.Sources.date*` (moved, not copied) | It is the same set less the months, renamed per D-1 |
| `dates.form.*` *(new)*, 51 catalog keys | key | `sources.page.date*` (renamed in place) | D-3 |
| `DateValueDisplay.MonthNameWidth` *(new)*: `.full`, `.short`, `.standalone`; `static func monthNames(_ width: MonthNameWidth, locale: Locale = .autoupdatingCurrent) -> [String]` *(new)*: 12 names from `Calendar(identifier: .gregorian)` with that locale's `monthSymbols`, `shortMonthSymbols` or `standaloneMonthSymbols` | type + func | The inline lookups in `DateRowDisplay.civil` and `DateValueTranscriptionMatch` | They are copies of one job; this replaces them (D-5) |
| `DateValueSelectOptions.months(locale:)` | func | `static var months` (replaced) | D-5 |

**Builds on.** `L10n.Dates` and its area-prefix naming; the `L10n.NameValue.form*` precedent; `DateValueDisplay`, the source of truth for user-visible date text ([`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md) § Display); `add-localized-string`.
**Deletes.** The 63 `L10n.Sources.date*` members (51 renamed, 12 month resources `dateMonthJanuary` to `dateMonthDecember` removed), their 63 `sources.page.date*` catalog keys likewise, `static var months`, and the inline `Calendar(identifier: .gregorian)` month lookups in `DateRowDisplay.civil`, `DateValueTranscriptionMatch.monthAlternation` and `monthNumber(_:)`.
**Next adds.** A new date-form string goes in `L10n.Dates` as `form*` with a `dates.form.*` key (STEP-5 writes it in `add-date-value`). S16-84 touches no date-form string.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — no write, list or loop changes.

### Edges

- **Neighbors.** English: `standaloneMonthSymbols` in `en_US` is "January" to "December", the catalog's values, so AC-1.2 holds and S16-83's type-select (J walks January, June, July) is unchanged. Another language: the picker follows the Mac's language, as the rows already do, even where the app's own copy stays English (the app ships English only).
- **Assumptions.** Option values stay `""`, `"1"` to `"12"`; `partBinding(.month, start:)` reads only the value. `standaloneMonthSymbols` of a Gregorian calendar has 12 entries in every locale.
- The mechanical key rule (D-3) is run over every moved key by the STEP-2 check.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no wire change.

### macOS

No layout change. The Month picker's labels come from D-5; the form's call becomes `DateValueSelectOptions.months()`.

### Strings

Moved per D-1 and D-3. Added: none. Removed: the 12 month resources and keys (D-5).

## 7. Steps

**STEP-1 — Move the members**
Files: `macos/App/Platform/L10n.swift`. Skill: `add-localized-string`.
Do: delete the 12 resources `dateMonthJanuary` to `dateMonthDecember` (lines 6649–6708, with the blank lines between them). Then cut the remaining block, lines 6529–6894 at the base (the blank lines between members included), out of `enum L10n.Sources` and paste it at the end of `enum L10n.Dates`, after `rowWithPhrase`'s closing brace (line 2984). Leave exactly one blank line at each seam: between `sourceDeletedNotice` and `artifactsCount`, between `dateMonthNone` and `dateDay` before the rename, and between `rowWithPhrase` and `formKindLabel`. In the pasted block only: rename each member per D-1 and each key per D-3, by hand or by `perl` scoped to the block; STEP-2's check and `check-localizable-xcstrings.py` (STEP-4) confirm the keys match. Leave every `defaultValue` and `comment` as it is.
Check: `awk '/^    enum Dates \{/,/^    enum NameValue \{/' macos/App/Platform/L10n.swift | grep -c 'static let form'` prints 51 (0 at the base); `awk '/^    enum Sources \{/,/^    enum Metadata \{/' macos/App/Platform/L10n.swift | grep -c 'static let date[A-Z]'` prints 0 (63 at the base); `rg '"sources\.page\.date' macos/App/Platform/L10n.swift` has no hit; `rg 'static let sourceDate' macos/App/Platform/L10n.swift` still lists the 14 `sourceDate*` resources. The build does not pass until STEP-4.

**STEP-2 — Rename and delete the catalog keys**
Files: `macos/App/Resources/Localizable.xcstrings`.
Do: run this once (not committed); it deletes the 12 month entries, renames each other key per D-3 and keeps every entry in place:

```bash
python3 - <<'EOF'
import json
path = "macos/App/Resources/Localizable.xcstrings"
data = json.load(open(path))
gone = "sources.page.dateMonth."
def new_key(k):
    if not k.startswith("sources.page.date"):
        return k
    rest = k[len("sources.page.date"):]
    return "dates.form." + rest[0].lower() + rest[1:]
data["strings"] = {
    new_key(k): v for k, v in data["strings"].items()
    if not (k.startswith(gone) and k != gone + "none")
}
open(path, "w").write(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
EOF
```

Check: this prints `ok 51 12`:

```bash
python3 - <<'EOF'
import json, subprocess
path = "macos/App/Resources/Localizable.xcstrings"
old = json.loads(subprocess.check_output(["git", "show", f"d49f96c:{path}"]))["strings"]
new = json.load(open(path))["strings"]
months = [k for k in old if k.startswith("sources.page.dateMonth.") and k != "sources.page.dateMonth.none"]
moved = [k for k in old if k.startswith("sources.page.date") and k not in months]
for k in moved:
    rest = k[len("sources.page.date"):]
    assert new["dates.form." + rest[0].lower() + rest[1:]] == old[k], k
assert not [k for k in new if k.startswith("sources.page.date")]
assert len(new) == len(old) - len(months)
assert [k for k in new if not k.startswith("dates.form.")] == [k for k in old if not k.startswith("sources.page.date")]
print("ok", len(moved), len(months))
EOF
```

**STEP-3 — Move the call sites, tests and identifier default**
Files: `macos/App/Features/Dates/DateValueEditorForm.swift`, `macos/App/Platform/DateValueDraft.swift`, `macos/ProvenenciaTests/DateValueDraftTests.swift`, `macos/ProvenenciaTests/DateValueSelectTests.swift`, `macos/ProvenenciaTests/SourcesModelTests.swift`.
Do: replace `L10n.Sources.date<X>` with `L10n.Dates.form<X>` in these five files, with one command that runs on macOS and Linux alike:

```bash
perl -pi -e 's/L10n\.Sources\.date(?=[A-Z])/L10n.Dates.form/g' macos/App/Features/Dates/DateValueEditorForm.swift macos/App/Platform/DateValueDraft.swift macos/ProvenenciaTests/DateValueDraftTests.swift macos/ProvenenciaTests/DateValueSelectTests.swift macos/ProvenenciaTests/SourcesModelTests.swift
```

Then set `accessibilityIdentifierPrefix`'s default and its doc comment in `DateValueEditorForm` to `"dates.form"` ("Prefix for control identifiers; hosts pass their own") (D-6). The 12 references `L10n.Dates.formMonthJanuary` to `formMonthDecember` left in `DateValueSelectOptions.months` and `DateValueSelectTests` are replaced in STEP-4.
Check: `rg 'L10n\.Sources\.date[A-Z]' macos` has no hit.

**STEP-4 — Month names from the calendar**
Files: `macos/App/Platform/DateValueDisplay.swift`, `macos/App/Platform/DateRowDisplay.swift` (`civil`), `macos/App/Features/Dates/DateValueTranscriptionMatch.swift` (`monthAlternation`, `monthNumber(_:)`), `macos/App/Features/Dates/DateValueEditorForm.swift` (`DateValueSelectOptions`, `monthSelect(start:)`), `macos/ProvenenciaTests/DateValueDisplayTests.swift`, `macos/ProvenenciaTests/DateValueSelectTests.swift`. Skills: `add-date-value`, `add-swift-test`.
Do: add `DateValueDisplay.MonthNameWidth` and `monthNames(_:locale:)` (Codebase fit). Move `DateRowDisplay.civil` onto `monthNames(.short, locale: locale)` and `DateValueTranscriptionMatch` onto `monthNames(.full, locale: locale) + monthNames(.short, locale: locale)` (`monthAlternation`) and the two lists (`monthNumber`), same order as today. Replace `static var months` with D-5's `static func months(locale:)`; `monthSelect(start:)` passes `DateValueSelectOptions.months()`. In `DateValueSelectTests`, `monthOptionsAreEmptyPlusOneThroughTwelve` reads `months(locale: Locale(identifier: "en_US"))` and checks the T-3 labels; add T-6 and T-7.
Check: `rg 'formMonth(January|February|March|April|May|June|July|August|September|October|November|December)\b' macos` has no hit; `python3 scripts/check-localizable-xcstrings.py` passes; `scripts/check-pr.sh` prints `check-pr: PASS`.; `rg 'Calendar\(identifier: \.gregorian\)' macos/App/Platform/DateRowDisplay.swift macos/App/Features/Dates/DateValueTranscriptionMatch.swift macos/App/Features/Dates/DateValueEditorForm.swift` has no hit; `DateRowDisplayTests` and `DateValueTranscriptionMatchTests` pass unchanged.

**STEP-5 — Docs and version**
Files: `.agents/skills/add-date-value/SKILL.md`, `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj`, `docs/deployment-plan/spike-15/completed.md`, `docs/deployment-plan/spike-15/deployment-plan.md` (map row), this plan (status).
Do: in `add-date-value` § Display (macOS), after "Qualifier/range templates live under `L10n.Dates`", add: "The shared form's copy is `L10n.Dates.form*` (`dates.form.*`); month names come from `DateValueDisplay.monthNames(_:locale:)`, never from catalog keys or a `Calendar` of the caller's own." Bump the version per the header. The map row's Status cell (`deployment-plan.md` line 162, last cell) becomes `Landed #N`. `completed.md` gets a paragraph at the top (newest first): "**S15-75 — The shared date form's copy moves to `L10n.Dates`** ([#N](https://github.com/Jake-Robins-Studios/provenencia/pull/N)). The date form's strings moved from `L10n.Sources.date*` (`sources.page.date…`) to `L10n.Dates.form*` (`dates.form.…`) with no copy change, and the Month picker names the months from the system calendar in the Mac's language, as the date rows do, so 12 month strings went. Product 0.60.1." This plan: Status `Landed in #N (date)` and a Landed note.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-75-date-form-strings.md` prints `0 error(s), 0 warning(s)`; `cat VERSION` matches `core/version.go` and all four `MARKETING_VERSION` lines.

Commits: STEP-1 to STEP-4 build only together, so they are one commit, subject "Move the date form's copy to the dates' strings and name the months from the calendar."; one for the version and docs. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | STEP-2 check | Catalog at `d49f96c` → after: 51 entries renamed per D-3, each identical; 12 month entries gone; no old key; every other key unchanged and in order | AC-1.1, D-3 |
| T-2 | Swift | `macos/ProvenenciaTests/DateValueDraftTests.swift` (every test naming a moved member) | Unchanged cases, now through `L10n.Dates.form*` → pass | AC-1.3, AC-2.1 |
| T-3 | Swift | `macos/ProvenenciaTests/DateValueSelectTests.swift` `monthOptionsAreEmptyPlusOneThroughTwelve`, `calendarOptionsUseTheFourProductCalendars` | `months(locale: en_US)`: values `""` … `"12"`; label 0 `L10n.string(L10n.Dates.formMonthNone)`, label 1 "January", label 12 "December". Calendar labels through `L10n.Dates.formCalendar*` | AC-1.2, AC-3.1 |
| T-4 | Swift | `macos/ProvenenciaTests/SourcesModelTests.swift` (line 350) | The incomplete date's error through `L10n.Dates.formUnsavableZone` → pass | AC-2.1 |
| T-5 | Script | `scripts/check-localizable-xcstrings.py` | Every app key is in the catalog → pass | AC-1.1, AC-2.2 |
| T-6 | Swift | `macos/ProvenenciaTests/DateValueSelectTests.swift` `monthOptionsFollowTheLocale` *(new)* | `months(locale: fr_FR)`: label 1 "janvier", label 12 "décembre", label 0 `L10n.string(L10n.Dates.formMonthNone)` | AC-3.2, D-5 |
| T-7 | Swift | `macos/ProvenenciaTests/DateValueDisplayTests.swift` `monthNamesFollowTheWidthAndLocale` *(new)* | `en_US`: `.full` [0] "January", `.short` [0] "Jan", `.standalone` [11] "December"; `fr_FR` `.standalone` [0] "janvier"; each list has 12 | D-5 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: the Xcode build (a missed call site), `check-localizable-xcstrings.py` (a key renamed in one file only) and `DateValueSelectTests`; `PVFloatingMenuSelectionTests` uses its own month titles and is unaffected.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name (`L10n.Sources.date`, `sources.page.date` as a catalog key, `DateValueSelectOptions.months` as a property) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — n/a, no brief
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] add-date-value states where the form's copy and month names come from (STEP-5)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — n/a
- [ ] Domain doc updated if a rule in docs/*.md changed — none changes
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a Source. On its page, open the Published date dialog. Choose Range, then About, then Show advanced. See Kind, Point / Range, the qualifier options, Earliest / not before, Latest / not after, Year, Month, Day, the time parts, Time zone with its prompt, Calendar and Phrase, worded as before. Open Month: "—", then January … December. With Month focused, type J three times: January, June, July.
2. Type Year `0`; see "Enter a year between 1 and 9999." Make Latest earlier than Earliest; see "The latest bound falls before the earliest bound. The date has to sit inside the window."
3. Open Add Source and Copy Source; their date block reads the same.
4. In the composer, add a date value; its form reads the same.
5. Set the Mac's language to French (System Settings → General → Language & Region), relaunch, open the date dialog: Month lists janvier … décembre; a dated Source's row on the Sources list also reads its month in French.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A key renamed in Swift but not in the catalog shows its raw key | `check-localizable-xcstrings.py` (T-5) fails on it |
| A catalog entry left under its old key is never caught (the lint does not see unused keys) | The STEP-2 check fails on any `sources.page.date` key |
| The catalog rewrite reformats or reorders the file | STEP-2's check asserts every other key is unchanged and in order |

**Stop and report if:**

- `L10n.Sources` holds a `date*` member other than the 63 of §4, or a `L10n.Dates.form*` member already exists.
- `rg` finds a use of one of the 63 members that is not written `L10n.Sources.<name>`, or a use of `DateValueSelectOptions.months` outside `DateValueEditorForm.swift` and `DateValueSelectTests.swift`.
- `standaloneMonthSymbols` for `en_US` does not print "January" … "December" on the build Mac.
- `check-localizable-xcstrings.py` or the Xcode build needs a change outside the STEP-1 to STEP-4 files.

## 12. Open questions

None.

## 13. PR

**Title:** S15-75 — The shared date form's copy moves to `L10n.Dates`
**Body:** objective in one sentence; the 51 members and keys moved per D-1 and D-3 with no copy change; the month names from the calendar (D-5); the STEP-2 check output; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-75-date-form-strings.md`.
