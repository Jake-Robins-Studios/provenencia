#!/usr/bin/env python3
"""Check that every page and every kit focus point marks the keyboard's region entries (S19-27).

    python3 scripts/check-region-entries.py

Next Region (^`) lands a window region on its entry stop: a control marked
`.pvRegionEntry(rank:)`, which the kit's focus points bind with
`.pvRegionEntryPoint()`. Two ways to forget, two checks:

  pages  every `case` arm of `WorkspaceDestinationHost.destination(for:)` has a
         row in ENTRY_FILES, every listed file holds a `pvRegionEntry(`, and
         every row names an arm that still exists.
  kit    each `.focused(` or `.focusable(` line (not `false`) in a file under
         `DesignSystem/Components/` has `pvRegionEntryPoint`, or a kit helper
         that applies it (`pvFieldFocus`, `PVFieldFocusModifier`), within 6
         lines either way, or its file is listed in KIT_EXEMPT with its reason.

scripts/lint.sh runs it as `region-entries`; exit 1 names what to add.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "macos" / "App"
HOST = APP / "Features" / "Workspace" / "WorkspaceDestinationHost.swift"
KIT = APP / "DesignSystem" / "Components"

# Each destination arm -> the files under macos/App/ that mark its entry stops.
ENTRY_FILES: dict[str, list[str]] = {
    "sourcesList": ["Features/Sources/SourcesListView.swift"],
    "sourcePage": ["Features/Sources/SourcePageIdentityHeader.swift"],
    "sourceGraph": [
        "Features/EvidenceGraph/EvidenceGraphHeader.swift",
        "Features/CitationComposer/CitationComposerEvidenceColumn.swift",
    ],
    "sourcePromote": ["Features/Promote/PromoteView.swift"],
    "metadata": ["Features/CatalogVocabulary/VocabularyListPane.swift"],
    "sourceTypes": ["Features/CatalogVocabulary/VocabularyListPane.swift"],
    "sourceTypePage": [
        "Features/SourceTypes/SourceTypePageHeader.swift",
        "Features/SourceTypes/SourceTypePageView.swift",
    ],
    "properties": ["Features/Properties/PropertiesView.swift"],
    "conclusionList": ["Features/Conclusions/ConclusionListPage.swift"],
    "conclusionDetail": ["Features/Conclusions/ConclusionDetailPage.swift"],
}

# Kit files that apply a focus of their own and need no entry point, with why.
KIT_EXEMPT: dict[str, str] = {
    "Confirm/PVConfirm.swift": "a sheet: no window region holds it",
    "FormDialog/PVFormDialog.swift": "a sheet: no window region holds it",
    "FocusRegion/PVRegionEntry.swift": "defines the point itself",
    "Input/PVFieldFocus.swift": "defines the point's helper; its modifier applies the point",
}

# A kit helper that applies the point for its caller.
POINT_HELPERS = ("pvRegionEntryPoint", "pvFieldFocus", "PVFieldFocusModifier")

# A focus point shares its modifier chain with the point within this many lines either way.
CHAIN = 6

SKILL_STEP = "add-workspace-place, Keyboard regions and title"


def destination_arms() -> list[str]:
    lines = HOST.read_text().splitlines()
    start = next(
        (i for i, line in enumerate(lines) if "private func destination(for presentation:" in line), None
    )
    if start is None:
        sys.exit(f"{HOST.relative_to(ROOT)}: no `private func destination(for presentation:`")
    arms: list[str] = []
    for line in lines[start + 1 :]:
        if line == "    }":
            break
        match = re.match(r"\s*case \.(\w+)\s*[(:]", line)
        if match:
            arms.append(match.group(1))
    return arms


def check_pages() -> list[str]:
    problems: list[str] = []
    arms = destination_arms()
    for arm in arms:
        if arm not in ENTRY_FILES:
            problems.append(
                f"{arm}: mark its entry stops with pvRegionEntry(rank:) and add its files to ENTRY_FILES"
                f" — {SKILL_STEP}"
            )
    for arm, files in ENTRY_FILES.items():
        if arm not in arms:
            problems.append(f"{arm}: ENTRY_FILES row has no destination arm; remove it")
            continue
        for name in files:
            path = APP / name
            if not path.exists():
                problems.append(f"{arm}: {name} does not exist")
            elif "pvRegionEntry(" not in path.read_text():
                problems.append(f"{arm}: {name} holds no pvRegionEntry( mark")
    return problems


def code_lines(path: Path) -> list[str]:
    return [line for line in path.read_text().splitlines() if not line.lstrip().startswith("//")]


def check_kit() -> list[str]:
    problems: list[str] = []
    focus = re.compile(r"\.focused\(|\.focusable\((?!\s*false)")
    for path in sorted(KIT.rglob("*.swift")):
        rel = path.relative_to(KIT).as_posix()
        if rel in KIT_EXEMPT:
            continue
        lines = code_lines(path)
        for i, line in enumerate(lines):
            if not focus.search(line):
                continue
            chain = lines[max(0, i - CHAIN) : i + CHAIN + 1]
            if any(helper in near for near in chain for helper in POINT_HELPERS):
                continue
            problems.append(
                f"{rel}:{i + 1}: `{line.strip()}` applies a focus with no .pvRegionEntryPoint() within {CHAIN} lines"
                " — apply it beside the focus, or list the file in KIT_EXEMPT with its reason (add-ui-component)"
            )
    return problems


def main() -> int:
    problems = check_pages() + check_kit()
    for problem in problems:
        print(f"region-entries: {problem}")
    if problems:
        return 1
    print("region-entries: every destination and kit focus point marks its entries")
    return 0


if __name__ == "__main__":
    sys.exit(main())
