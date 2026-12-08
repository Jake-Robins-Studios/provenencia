# Shared by scripts/lint.sh, test.sh, perf.sh and gate.sh: the Go build
# settings, the --base and --help arguments, the logs directory, and the
# PASS/FAIL/SKIP lines. Sourced, not run.
#
# A script that sources this sets CHECKS_NAME (the word its last line starts
# with). A script that runs checks calls checks_args "$@" first; a targeted
# run (test.sh go, lint.sh vet) needs only the Go settings below.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

# The one place the Go settings live. fts5: catalog_search_fts needs it (the
# go-sqlite3 amalgamation). PROVENENCIA_NO_SYNC: fixture commits skip the drive
# flush; without it a package run takes many minutes (TestCommitIsDurable
# clears it itself). Never set it for the app.
go_env=(CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1)
go_tags=(-tags fts5)

base=""
failed=()

# checks_help prints the calling script's header comment.
checks_help() { awk 'NR > 1 && /^set -uo pipefail/ { exit } NR > 1' "$0"; }

# checks_args reads --base <ref> and -h/--help, and leaves every other
# argument in rest. It sets base and makes the logs directory.
checks_args() {
  rest=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --base) base="$2"; shift 2 ;;
      -h|--help) checks_help; exit 0 ;;
      *) rest+=("$1"); shift ;;
    esac
  done
  if [[ -z "$base" ]]; then
    base="$(git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main 2>/dev/null || true)"
  fi
  # gate.sh hands its logs directory to the scripts it runs, so one run keeps one.
  local tmp="${TMPDIR:-/tmp}"
  logs="${CHECKS_LOGS:-$(mktemp -d "${tmp%/}/checks.XXXXXX")}"
}

# checks_no_args refuses any argument checks_args left over.
checks_no_args() {
  [[ ${#rest[@]} -eq 0 ]] && return 0
  echo "$CHECKS_NAME: unknown argument ${rest[0]} (see $0 --help)" >&2
  exit 2
}

# Files changed against base, committed or not, that still exist.
changed() { git diff --name-only --diff-filter=ACMR "$base" -- "$@"; }

# go_changed says whether the branch adds, changes or deletes Go code, or one
# of the extra paths it is given. core/version.go does not count: a version
# bump changes no behavior, but it rebuilds every package that imports core,
# so it alone would rerun every Go suite (go_reader_packages runs the one test
# that reads it). Untracked files count; with no base, everything counts. CI's
# path filter (.github/workflows/go-test.yml) holds the same list.
go_changed() {
  [[ -z "$base" ]] && return 0
  [[ -n "$(branch_files api core go.mod go.sum "$@" | grep -v '^core/version\.go$')" ]]
}

# branch_files lists the files the branch adds, changes or deletes against
# base, untracked ones included, under the paths given (all, with none). A
# renamed file is listed under both paths (--no-renames), so a test that still
# reads the old path counts it.
branch_files() {
  git diff --no-renames --name-only "$base" -- "$@"
  git ls-files --others --exclude-standard -- "$@"
}

# go_reader_packages prints the Go packages whose tests read a file the branch
# changed outside the Go code, as ./<dir>, one per line. A test names such a
# file by a "../"-relative string literal (api/ffi reads the Swift files that
# copy Go's vocabulary; a few core packages read docs), so the list is read
# from the tests and kept nowhere else. ./core is added when VERSION or
# core/version.go changed: TestVersion reads both.
go_reader_packages() {
  branch_files | python3 -c '
import os, re, subprocess, sys
changed = set(sys.stdin.read().split())
pkgs = set()
if changed & {"VERSION", "core/version.go"}:
    pkgs.add("./core")
tests = subprocess.run(["git", "ls-files", "api/*_test.go", "core/*_test.go"],
                       capture_output=True, text=True, check=True).stdout.split()
for test in tests:
    here = os.path.dirname(test)
    with open(test, encoding="utf-8") as f:
        for lit in re.findall(r"\"((?:\.\./)+[^\"]+)\"", f.read()):
            if os.path.normpath(os.path.join(here, lit)) in changed:
                pkgs.add("./" + here)
print("\n".join(sorted(pkgs)))
'
}

run() {
  local name="$1"; shift
  local start=$SECONDS
  if "$@" >"$logs/$name.log" 2>&1; then
    printf 'PASS  %-17s %4ss\n' "$name" $((SECONDS - start))
  else
    printf 'FAIL  %-17s %4ss\n' "$name" $((SECONDS - start))
    tail -n 40 "$logs/$name.log" | sed 's/^/      /'
    failed+=("$name")
  fi
}

# run_bg starts a check like run does, in the background; wait_bg waits for
# every one started, then prints their lines in the order they were started.
# Use them for suites that do not read each other's output. A background job
# ignores Ctrl-C, so the first run_bg traps it and stops every started suite
# and what it runs (an xcodebuild left running would load the next gate).
bg_names=()
bg_pids=()
kill_tree() {
  local child
  for child in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$child"; done
  kill -TERM "$1" 2>/dev/null
}
stop_bg() {
  local pid
  for pid in ${bg_pids[@]+"${bg_pids[@]}"}; do kill_tree "$pid"; done
  exit 130
}
run_bg() {
  local name="$1"; shift
  [[ ${#bg_pids[@]} -eq 0 ]] && trap stop_bg INT TERM
  ( failed=(); run "$name" "$@" >"$logs/$name.line"; [[ ${#failed[@]} -eq 0 ]] ) &
  bg_names+=("$name")
  bg_pids+=("$!")
}
wait_bg() {
  local i
  for i in "${!bg_pids[@]}"; do
    wait "${bg_pids[$i]}" || failed+=("${bg_names[$i]}")
    cat "$logs/${bg_names[$i]}.line"
  done
  bg_names=()
  bg_pids=()
  trap - INT TERM
}

skip() { printf 'SKIP  %-17s       %s\n' "$1" "$2"; }

on_mac() { [[ "$(uname -s)" == "Darwin" ]]; }

# checks_finish prints the last line and exits: "<name>: PASS" or
# "<name>: FAIL <checks>", with the logs directory.
checks_finish() {
  if [[ ${#failed[@]} -eq 0 ]]; then
    echo "$CHECKS_NAME: PASS${1:+ ($1)}  (logs: $logs)"
    exit 0
  fi
  echo "$CHECKS_NAME: FAIL  ${failed[*]}  (logs: $logs)"
  exit 1
}
