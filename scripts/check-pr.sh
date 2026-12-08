#!/usr/bin/env bash
# The deterministic gate for a PR branch: every check here answers yes or no.
# Inside the loop the implementer runs it with --fast before it reports, and the
# orchestrator runs it with --quick beside the reviewers; the orchestrator runs
# it once in full, on the merged head, before hand-off (.agents/skills/ship-pr).
# CI runs the same Go and localizable commands on non-draft PRs, but not the Xcode tests or go-perf: this gate, on the user's
# Mac, is the only place they run, so a full run must pass there before merge.
#
#   scripts/check-pr.sh [--base <ref>] [--quick | --fast]
#
# --base   what the branch is compared against for "changed files"
#          (default: merge-base with origin/main)
# --quick  skip go-perf. A quick PASS prints "check-pr: PASS (quick)" and does
#          not stand in for the full run before hand-off.
# --fast   run only the checks that take seconds: diff-check, gofmt, go-vet
#          (which compiles every Go package and its tests), localizable,
#          guidance-names, plan-docs and patterns. A fast PASS prints
#          "check-pr: PASS (fast)": the implementer's bar before it reports,
#          never a gate.
#
# Checks, in order:
#   diff-check    git diff --check: whitespace errors and conflict markers
#   gofmt         gofmt -l on the Go files this branch changes
#   go-vet        go vet -tags fts5 ./api/... ./core/...
#   localizable   scripts/check-localizable-xcstrings.py
#   guidance-names  scripts/check-guidance-names.py: every code name and repo path a
#                 skill, Cursor rule or client doc cites still exists, and every kit Components or Recipes folder has a DesignSystem README row, and every non-Swift file in a synchronized Xcode folder is a membership exception
#   plan-docs     scripts/check-plan-docs.py on the plans and open briefs this branch changes
#   patterns      scripts/check-patterns.py: no line this branch adds has the
#                 shape of a known review trap (SQL built from a value, a bare
#                 Text("…"), a hand-built IN list, …)
#   (--fast stops here)
#   go-test       PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./api/... ./core/...
#   go-verify     the same suite with PROVENENCIA_GRAPH_VERIFY=1: every commit
#                 compares each loaded cache with the catalog, and a mismatch
#                 fails the write. Every timing test (a top-level name ending
#                 in Perf) runs in it on its small fixture and checks no time.
#   xcode-test    xcodebuild test (ProvenenciaTests). Not run in CI. macOS only:
#                 anywhere else it fails, because a PR is not checked without it.
#                 The Swift files this branch changes are touched first, so an
#                 incremental build recompiles them and prints their warnings.
#   swift-warnings  no Swift compiler warning in xcode-test's build output. main
#                 builds with none, so any warning here is the branch's.
#   localizable-built  the strings lint again, after xcode-test's build: Xcode's
#                 string extraction rewrites Localizable.xcstrings while it builds,
#                 so a key it adds (an empty "" from a `= ""` default) shows only now.
#   go-perf       skipped by --quick, and skipped when the branch changes
#                 nothing under api/ or core/ (core/version.go aside), not
#                 go.mod or go.sum, and not this script or perf-report.py: no
#                 budget, and no way of timing one, can move. Otherwise it is
#                 the only place a time budget is checked: every Go test whose
#                 top-level name ends in Perf, at full size, one package at a
#                 time, with PROVENENCIA_PERF=1 (core/perftest: the median of 7
#                 runs, and of 21 when the first median is over). macOS only, as
#                 xcode-test is: a busy Mac misses budgets, so it runs last, and
#                 when it fails with the one-minute load average above half the
#                 cores, it says so. Each figure is appended to
#                 provenencia-perf.jsonl in the repository's git directory, and
#                 scripts/perf-report.py prints it beside the figure on main.
#
# Exit 0 only when every check passes. Logs for a failed check are printed;
# all logs stay in the directory named on the last line.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

base=""
quick=0
fast=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --base) base="$2"; shift 2 ;;
    --quick) quick=1; shift ;;
    --fast) fast=1; shift ;;
    -h|--help) awk 'NR > 1 && /^set -uo pipefail/ { exit } NR > 1' "$0"; exit 0 ;;
    *) echo "check-pr: unknown argument $1" >&2; exit 2 ;;
  esac
done
if [[ $quick -eq 1 && $fast -eq 1 ]]; then
  echo "check-pr: --quick and --fast are exclusive" >&2; exit 2
fi
if [[ -z "$base" ]]; then
  base="$(git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main)"
fi

logs="$(mktemp -d "${TMPDIR:-/tmp}/check-pr.XXXXXX")"
failed=()

# Files changed against base, committed or not, that still exist.
changed() { git diff --name-only --diff-filter=ACMR "$base" -- "$@"; }

run() {
  local name="$1"; shift
  local start=$SECONDS
  if "$@" >"$logs/$name.log" 2>&1; then
    printf 'PASS  %-14s %4ss\n' "$name" $((SECONDS - start))
  else
    printf 'FAIL  %-14s %4ss\n' "$name" $((SECONDS - start))
    tail -n 40 "$logs/$name.log" | sed 's/^/      /'
    failed+=("$name")
  fi
}

skip() { printf 'SKIP  %-14s       %s\n' "$1" "$2"; }

# perf_relevant: the branch adds, changes or deletes a file the timing tests
# build from (the Go module, its embedded SQL and fixtures), other than the
# version line, or the scripts that run and report them.
perf_relevant() {
  [[ -n "$(git diff --name-only "$base" -- api core go.mod go.sum scripts/check-pr.sh scripts/perf-report.py | grep -v '^core/version\.go$')" ]]
}

gofmt_changed() {
  local files bad
  files="$(changed '*.go')"
  [[ -z "$files" ]] && return 0
  # shellcheck disable=SC2086
  bad="$(gofmt -l $files)"
  [[ -z "$bad" ]] && return 0
  echo "gofmt would rewrite:"; echo "$bad"; return 1
}

plan_docs_changed() {
  local docs
  docs="$(changed 'docs/deployment-plan/*/prs/*.md' 'docs/deployment-plan/*/design/*.md' \
    | grep -v '/design/archive/' \
    | grep -E '/(S[0-9]+-[0-9]+|S[0-9]+-D[0-9]+)-[a-z0-9-]+\.md$' || true)"
  [[ -z "$docs" ]] && { echo "no plans or briefs changed"; return 0; }
  # shellcheck disable=SC2086
  python3 scripts/check-plan-docs.py $docs
}

xcode_test() {
  local files
  files="$(changed 'macos/*.swift')"
  # shellcheck disable=SC2086
  [[ -n "$files" ]] && touch $files
  NSUnbufferedIO=YES xcodebuild test \
    -project macos/Provenencia.xcodeproj \
    -scheme Provenencia \
    -destination 'platform=macOS' \
    -only-testing:ProvenenciaTests \
    CODE_SIGNING_ALLOWED=NO
}

# go_perf runs the timing tests at full size, alone: -p 1 runs one package at a
# time, and verify mode is off so no commit rebuilds a cache. Each figure goes
# to the history file the report reads.
go_perf() {
  local dirty=()
  [[ -n "$(git status --porcelain --untracked-files=no)" ]] && dirty=(PROVENENCIA_PERF_DIRTY=1)
  env -u PROVENENCIA_GRAPH_VERIFY CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_PERF=1 \
    PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" ${dirty[@]+"${dirty[@]}"} \
    go test -tags fts5 -run 'Perf$' -p 1 -timeout 45m ./api/... ./core/...
}

swift_warnings() {
  local warnings
  # A warning with no source location (a key path or Sendable check the
  # compiler raises module-wide) prints as "<unknown>:0: warning:"; one inside
  # a macro expansion (#expect, @Test) names an "@__swiftmacro_….swift" file.
  warnings="$(grep -E '^([^ ]+\.swift:[0-9]+:[0-9]+|<unknown>:0): warning:' "$logs/xcode-test.log" \
    | sed "s|^$ROOT/||" | sort -u)"
  [[ -z "$warnings" ]] && return 0
  echo "Swift warnings:"
  echo "$warnings"
  return 1
}

echo "check-pr: against $(git rev-parse --short "$base")"
run diff-check  git diff --check "$base"
run gofmt       gofmt_changed
run go-vet      env CGO_ENABLED=1 go vet -tags fts5 ./api/... ./core/...
run localizable python3 scripts/check-localizable-xcstrings.py
run guidance-names python3 scripts/check-guidance-names.py
run plan-docs   plan_docs_changed
run patterns    python3 scripts/check-patterns.py --base "$base"
if [[ $fast -eq 1 ]]; then
  if [[ ${#failed[@]} -eq 0 ]]; then
    echo "check-pr: PASS (fast)  (logs: $logs)"
    exit 0
  fi
  echo "check-pr: FAIL  ${failed[*]}  (logs: $logs)"
  exit 1
fi
# PROVENENCIA_NO_SYNC: fixture commits skip the drive flush (TestCommitIsDurable clears it).
run go-test     env CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./api/... ./core/...
run go-verify   env CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 ./api/... ./core/...
if [[ "$(uname -s)" == "Darwin" ]]; then
  run xcode-test xcode_test
  run swift-warnings swift_warnings
  run localizable-built python3 scripts/check-localizable-xcstrings.py
else
  skip xcode-test "not macOS"
  skip swift-warnings "not macOS"
  failed+=("xcode-test (needs macOS)")
fi
if [[ $quick -eq 1 ]]; then
  skip go-perf "--quick"
elif ! perf_relevant; then
  skip go-perf "no change under api/, core/, go.mod, go.sum or the perf scripts"
elif [[ "$(uname -s)" == "Darwin" ]]; then
  perf_log="$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl"
  perf_commit="$(git rev-parse HEAD)"
  # A busy Mac misses budgets the code meets: read the load before go-perf, so
  # a failure can say so. When either read fails, no line is printed.
  load="$(sysctl -n vm.loadavg 2>/dev/null | awk '{ print $2 }')"
  cores="$(sysctl -n hw.logicalcpu 2>/dev/null)"
  run go-perf go_perf
  if [[ " ${failed[*]-} " == *" go-perf "* && -n "$load" && -n "$cores" ]] \
    && awk -v l="$load" -v c="$cores" 'BEGIN { exit !(l > c / 2) }'; then
    echo "go-perf: the Mac was busy (load $load on $cores cores); run check-pr again when it is idle"
  fi
  python3 scripts/perf-report.py --log "$perf_log" --commit "$perf_commit" --base "$base"
else
  skip go-perf "not macOS"
  failed+=("go-perf (needs macOS)")
fi

if [[ ${#failed[@]} -eq 0 ]]; then
  if [[ $quick -eq 1 ]]; then
    echo "check-pr: PASS (quick)  (logs: $logs)"
  else
    echo "check-pr: PASS  (logs: $logs)"
  fi
  exit 0
fi
echo "check-pr: FAIL  ${failed[*]}  (logs: $logs)"
exit 1
