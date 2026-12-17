#!/usr/bin/env python3
"""Route a Provenencia PR's reviewers from its diff (ship-pr §3, quick-pr).

This file holds the routing table: which `pr-reviewer` lenses a diff calls
for, by the paths it touches and by what its added lines do. The ship-pr and
quick-pr skills name this script instead of keeping their own copy of the
paths, so there is one list to keep right.

    python3 scripts/route-reviewers.py [--base REF] [--head REF]
    python3 scripts/route-reviewers.py --check-folders

--base           default: merge-base of HEAD with origin/main
--head           default: HEAD
--check-folders  check the table instead of routing a diff: every folder
                 below core/ and api/ that holds Go code is routed by a
                 folder entry or listed in EXEMPT_FOLDERS. scripts/lint.sh
                 runs it; exit 1 names the folders that are neither.

Prints RUN or SKIP for each reviewer with the files that matched, then a
line ready to paste into the ship log. Routing a diff exits 0 always: it
informs, it does not gate. The orchestrator still reads the diff: code that loads a
stored number, weight or list from the catalog and trusts its size or range
gets the security and performance reviewer wherever it lives, and no path
list can see that.

When a PR adds a package that loops over, keys, joins or derives from data
the app did not write, the same PR adds it to SECURITY_PATHS below.

Route by folder where a concern lives in one: a folder whose code a lens
should read and that no entry matches is a finding against this table, not
a reason to skip the reviewer (ship-pr §3). --check-folders holds that rule
for Go: a new folder is routed or exempt, with its reason, in the PR that
adds it.
"""
from __future__ import annotations

import argparse
import fnmatch
import os
import re
import subprocess
import sys

# Paths are prefixes ("core/ingest/") or globs ("*.entitlements").
UX_PATHS = [
    "macos/App/",
    "*Localizable.xcstrings",
    "core/apperr/",
]

SECURITY_PATHS = [
    # Ingest, object store, derivatives, raster
    "core/ingest/", "core/objectpath/", "core/objectstore/",
    "core/derivatives/", "core/raster/",
    # Identity, project open, FFI
    "core/identity/", "core/catalogsession/", "api/ffi/",
    # SQL: every query lives under core/database, and migrations change the
    # schema another project's catalog is checked against
    "core/database/",
    # Swift reads of project files
    "macos/App/Platform/ProjectFiles.swift",
    "macos/App/Platform/ThumbnailCache.swift",
    # Swift image decoders: bytes from a project file
    "macos/App/Platform/BoundedImageDecode.swift",
    "macos/App/Platform/ImageHeaderDecode.swift",
    "macos/App/Platform/CachedThumbnail.swift",
    "*.entitlements",
    # URL and locator code
    "core/urlshape/", "core/locator/", "core/valuecodec/",
    # Citation formats: a stored template parsed and rendered on every page
    "core/citationformat/",
    # Matching layers: stored numbers, weights and lists the code trusts
    "core/matchregistry/", "core/valuecompare/", "core/propertycompare/",
    "core/subjectcompare/", "core/subjectprofile/", "core/segmentcompare/",
    "core/kinship/", "core/recordlinks/", "core/shortlist/",
    "core/graphalign/", "core/autoreconcile/",
    # The C library's entry point: every byte from the app crosses it
    "api/libprovenencia/",
    # Install identity and the project folder it creates and opens
    "core/onboarding/",
    # The audited write closure every catalog write runs in
    "core/writes/",
    # Vocabulary rules the engine loops over and keys by stored terms
    "core/connectrules/", "core/hops/", "core/vocabkey/",
    # Values parsed back from the catalog, history or a hit
    "core/workspacelocation/", "core/datevalue/", "core/namevalue/",
    "core/ref/",
    # Typed query text, parsed into FTS terms
    "core/search/",
    # The read check every stored depiction passes before it reaches the app
    "core/depictionvalue/",
]

PERFORMANCE_PATHS = [
    "core/database/", "core/search/", "core/derivatives/", "core/raster/",
    # Run on every write or every Event's title, and graph walks
    "core/writes/", "core/eventtitle/", "core/hops/",
    # The title collation every list sorted by title runs per row, under a lock
    "core/conclusiontitle/",
    # Graph, list and cache code, by name
    "*graph*", "*Graph*", "*cache*", "*Cache*", "*List*.swift",
    # Feature models
    "macos/App/Features/*Model.swift", "macos/App/Features/*Models.swift",
    # The workspace session's query cache, and the memo it builds on
    "macos/App/Features/Workspace/Session/", "macos/App/Platform/Memo.swift",
]

# Folders below core/ and api/ that hold Go code and need no lens beyond the
# two every PR gets. Each line says why; a folder that reads stored data or
# typed text, or runs per row, gets a route above instead.
EXEMPT_FOLDERS = [
    # Pure value types with no parse of untrusted text: a reader's rules
    # are reviewed where the queries live, under core/database/
    "core/propertymeta/", "core/slug/", "core/valuemark/",
    # Generated from engine.proto; the handlers that read it are api/ffi/
    "api/proto/",
    # Test and timing support, built into no app code
    "core/goldenfile/", "core/internal/", "core/perftest/",
    # Built into the engine, but one atomic add per unit of work; reads no data
    "core/workcount/",
]

# Added lines that call for a lens wherever the file lives.
SQL_RE = re.compile(r"\b(SELECT\s|INSERT\s+INTO|UPDATE\s+\w+\s+SET|DELETE\s+FROM|CREATE\s+(TABLE|INDEX))")
URL_RE = re.compile(r"\b(URL\(string:|NSWorkspace\.shared\.open|url\.Parse\()")
CONTENT_TRIGGERS = [
    # (lens, file glob, regex, why)
    ("security", "*.go", SQL_RE, "builds SQL"),
    ("security", "*.swift", URL_RE, "opens or parses a URL"),
    ("security", "*.go", URL_RE, "parses a URL"),
]

REVIEWERS = [
    # (name, ship-log id, always)
    ("Conformance and regression", "CON", True),
    ("Maintainability", "MNT", True),
    ("User experience", "UX", False),
    ("Security and performance", "SEC+PRF", False),
]


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def matches(path: str, pattern: str) -> bool:
    if pattern.endswith("/"):
        return path.startswith(pattern)
    if any(c in pattern for c in "*?["):
        return fnmatch.fnmatch(path, pattern) or fnmatch.fnmatch(path.rsplit("/", 1)[-1], pattern)
    return path == pattern


def path_hits(files: list[str], patterns: list[str], code_only: bool = False) -> list[str]:
    return [f for f in files
            if not (code_only and f.endswith(".md")) and any(matches(f, p) for p in patterns)]


def go_folders(roots: tuple[str, ...] = ("core", "api")) -> list[str]:
    """Every folder strictly below the roots that holds a .go file, as "core/x/"."""
    found: set[str] = set()
    for root in roots:
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = [d for d in dirnames if not d.startswith(".") and d != "testdata"]
            if dirpath != root and any(f.endswith(".go") for f in filenames):
                found.add(dirpath.replace(os.sep, "/") + "/")
    return sorted(found)


def unrouted_folders(folders: list[str]) -> list[str]:
    """The folders no folder entry routes and EXEMPT_FOLDERS does not list."""
    entries = [p for p in UX_PATHS + SECURITY_PATHS + PERFORMANCE_PATHS + EXEMPT_FOLDERS
               if p.endswith("/")]
    return [f for f in folders if not any(f.startswith(p) for p in entries)]


def check_folders() -> int:
    missing = unrouted_folders(go_folders())
    if not missing:
        print("route-reviewers: every Go folder under core/ and api/ is routed or exempt")
        return 0
    print("route-reviewers: Go folders no reviewer route names and EXEMPT_FOLDERS does not list:")
    for f in missing:
        print(f"  {f}")
    print("Route each in SECURITY_PATHS, PERFORMANCE_PATHS or UX_PATHS, or add it to "
          "EXEMPT_FOLDERS with the reason.")
    return 1


def added_lines(base: str, head: str) -> list[tuple[str, int, str]]:
    out: list[tuple[str, int, str]] = []
    path, line = "", 0
    for raw in git("diff", "-U0", "--no-color", f"{base}...{head}").splitlines():
        if raw.startswith("+++ "):
            path = raw[6:] if raw.startswith("+++ b/") else ""
        elif raw.startswith("@@"):
            m = re.search(r"\+(\d+)", raw)
            line = int(m.group(1)) if m else 0
        elif raw.startswith("+") and path:
            out.append((path, line, raw[1:]))
            line += 1
    return out


def content_hits(lines: list[tuple[str, int, str]], lens: str) -> list[str]:
    hits: dict[str, str] = {}
    for path, num, text in lines:
        if path.endswith("_test.go") or "Tests/" in path:
            continue
        for t_lens, glob, regex, why in CONTENT_TRIGGERS:
            if t_lens == lens and fnmatch.fnmatch(path, glob) and regex.search(text):
                hits.setdefault(path, f"{path}:{num} ({why})")
    return list(hits.values())


def summarize(items: list[str], limit: int = 6) -> str:
    shown = ", ".join(f"`{i}`" for i in items[:limit])
    return shown + (f" and {len(items) - limit} more" if len(items) > limit else "")


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--base")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--check-folders", action="store_true")
    args = ap.parse_args(argv)
    if args.check_folders:
        return check_folders()
    base = args.base
    if not base:
        try:
            base = git("merge-base", args.head, "origin/main").strip()
        except subprocess.CalledProcessError:
            base = git("merge-base", args.head, "main").strip()

    files = [f for f in git("diff", "--name-only", f"{base}...{args.head}").splitlines() if f]
    lines = added_lines(base, args.head)

    ux = path_hits(files, UX_PATHS)
    sec = path_hits(files, SECURITY_PATHS, code_only=True)
    sec += [h for h in content_hits(lines, "security") if h.split(":")[0] not in sec]
    prf = path_hits(files, PERFORMANCE_PATHS, code_only=True)

    print(f"route-reviewers: {git('rev-parse', '--short', base).strip()}...{args.head}, {len(files)} file(s)")
    run_ids: list[str] = []
    skipped: list[str] = []
    for name, rid, always in REVIEWERS:
        if always:
            print(f"RUN   {rid:<8} {name}: every PR")
            run_ids.append(rid)
        elif rid == "UX":
            if ux:
                print(f"RUN   {rid:<8} {name}: {summarize(ux)}")
                run_ids.append(rid)
            else:
                print(f"SKIP  {rid:<8} {name}: no `macos/App/**`, strings, or `core/apperr`")
                skipped.append(f"UX (no `macos/App/**`, strings, or error codes)")
        else:
            if sec or prf:
                why = []
                if sec:
                    why.append(f"security: {summarize(sec)}")
                if prf:
                    why.append(f"performance: {summarize(prf)}")
                print(f"RUN   {rid:<8} {name}: {'; '.join(why)}")
                run_ids.append(rid)
            else:
                print(f"SKIP  {rid:<8} {name}: no security or performance path, no added SQL or URL code")
                skipped.append("SEC+PRF (no security or performance path, no added SQL or URL code)")

    log = f"Reviewers: {', '.join(run_ids)}."
    if skipped:
        log += f" Skipped: {'; '.join(skipped)}."
    print()
    print(f"Ship log: {log}")
    print("Also read the diff: code that trusts the size or range of a stored number, "
          "weight or list gets SEC+PRF wherever it lives. When unsure, dispatch.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
