#!/usr/bin/env python3
"""Print each timing figure of a commit beside its last figure on main.

scripts/perf.sh's go-perf and swift-perf steps append one JSON line per figure
to a history file (core/perftest, S20-23 D-8; PerfTest in
macos/ProvenenciaTests/Timing.swift, S20-28 D-7). This prints the latest record of each
test and what at --commit against the newest record (by "at") whose commit is
an ancestor of --base, so a slow creep shows before it fails. A figure with no
record on main prints "—". Creep is information, not a gate: the exit is 0,
also for a missing or empty log.

    python3 scripts/perf-report.py --log FILE --commit SHA --base REF

Exit 2 on bad arguments.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DASH = "—"


def records(path: Path) -> list[dict]:
    """Every parsable line of the log; a line that does not parse is skipped."""
    out: list[dict] = []
    try:
        text = path.read_text()
    except OSError:
        return out
    for line in text.splitlines():
        try:
            rec = json.loads(line)
        except ValueError:
            continue
        if isinstance(rec, dict) and all(k in rec for k in ("commit", "at", "test", "what", "ns")):
            out.append(rec)
    return out


def is_ancestor(commit: str, base: str, cache: dict[str, bool]) -> bool:
    if commit not in cache:
        cache[commit] = bool(commit) and subprocess.run(
            ["git", "merge-base", "--is-ancestor", commit, base],
            cwd=ROOT, capture_output=True,
        ).returncode == 0
    return cache[commit]


def figure(rec: dict) -> float:
    """The figure a record reports: milliseconds, or the ratio of a ratio record."""
    if rec.get("den_ns"):
        return rec["ns"] / rec["den_ns"]
    return rec["ns"] / 1e6


def show(rec: dict | None, value: float | None = None) -> str:
    if rec is None:
        return DASH
    v = figure(rec) if value is None else value
    return f"{v:.2f}x" if rec.get("den_ns") else f"{v:.1f} ms"


def budget(rec: dict) -> str:
    if rec.get("den_ns"):
        return f"{rec.get('ratio', 0):.2f}x" if rec.get("ratio") else DASH
    b = rec.get("budget_ns", 0)
    return f"{b / 1e6:.0f} ms" if b else DASH


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--log", required=True)
    ap.add_argument("--commit", required=True)
    ap.add_argument("--base", required=True)
    args = ap.parse_args()

    recs = records(Path(args.log))
    mine: dict[tuple[str, str], dict] = {}
    for r in sorted((r for r in recs if r["commit"] == args.commit), key=lambda r: r["at"]):
        mine[(r["test"], r["what"])] = r
    if not mine:
        print("perf-report: no figures")
        return 0

    cache: dict[str, bool] = {}
    base: dict[tuple[str, str], dict] = {}
    for r in sorted((r for r in recs if not r.get("dirty")), key=lambda r: r["at"]):
        key = (r["test"], r["what"])
        if key in mine and r["commit"] != args.commit and is_ancestor(r["commit"], args.base, cache):
            base[key] = r

    rows = [("test", "what", "figure", "budget", "on main", "change")]
    for key in sorted(mine):
        r, b = mine[key], base.get(key)
        change = DASH
        if b is not None and figure(b) > 0:
            change = f"{(figure(r) - figure(b)) / figure(b) * 100:+.0f}%"
        rows.append((key[0], key[1], show(r), budget(r), show(b), change))
    widths = [max(len(row[i]) for row in rows) for i in range(len(rows[0]))]
    for row in rows:
        print("  ".join(cell.ljust(widths[i]) for i, cell in enumerate(row)).rstrip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
