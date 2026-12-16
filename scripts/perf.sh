#!/usr/bin/env bash
# The time budgets: the only place one is checked. Mac only, and the Mac should
# be idle. Three steps, each run only when the branch could move it:
#
#   swift-build  scripts/test.sh swift-build: builds the app and its tests.
#   go-perf      every Go test whose top-level name ends in Perf, at full size,
#                one package at a time, with PROVENENCIA_PERF=1 (core/perftest).
#   swift-perf   scripts/test.sh swift-perf: every Swift <Name>PerfTests suite,
#                at full size, one test at a time (PerfTest, Timing.swift).
#
# One decision rule serves every budget: the median of 7 runs; over budget, the
# median of 21 decides. About 7 minutes. gate.sh runs this right after lint.sh,
# before the test suites.
#
#   scripts/perf.sh [--base <ref>]
#
# --base  the commit perf-report.py compares each figure with (default:
#         merge-base with origin/main)
#
# Which steps run is decided here, from the files the branch adds, changes or
# deletes against --base (untracked ones included):
#   go-perf                 under api/, core/ but core/version.go, go.mod, go.sum,
#                           or one of the perf scripts
#   swift-build, swift-perf under macos/, or one of the perf scripts
# The perf scripts are scripts/perf.sh, perf-report.py, test.sh and
# lib/checks.sh. A step the branch cannot move prints SKIP; with all three
# skipped the run prints "perf: PASS" at once. Off macOS a step that would run
# fails with "(needs macOS)". A failed swift-build skips swift-perf and fails.
#
# Each figure is appended to provenencia-perf.jsonl in the repository's git
# directory, and scripts/perf-report.py prints it beside the figure on main.
# Before go-perf and again before swift-perf it waits for the Mac to settle:
# CPU use at or under half, checked every 5 seconds for up to a minute. Still
# busy after that, that step does not run and fails with a "the Mac is busy"
# line: something else is running, so the orchestrator asks the user before it
# runs perf again.
# Exit 0 only when every step that ran holds; the last line is "perf: PASS".
set -uo pipefail
CHECKS_NAME=perf
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"
checks_args "$@"
checks_no_args

# The scripts a perf run goes through: a change to one moves every figure.
perf_scripts=(scripts/perf.sh scripts/perf-report.py scripts/test.sh scripts/lib/checks.sh)

want_go=0
want_swift=0
go_changed "${perf_scripts[@]}" && want_go=1
swift_changed "${perf_scripts[@]}" && want_swift=1

# wanted says whether the branch could move step $1.
wanted() {
  case "$1" in
    go-perf) [[ $want_go -eq 1 ]] ;;
    swift-build | swift-perf) [[ $want_swift -eq 1 ]] ;;
    *) return 1 ;;
  esac
}

# skip_reason prints why step $1 does not run when the branch cannot move it.
skip_reason() {
  case "$1" in
    go-perf) echo "no change under api/, core/, go.mod, go.sum or the perf scripts" ;;
    swift-build | swift-perf) echo "no change under macos/ or the perf scripts" ;;
    *) return 1 ;;
  esac
}

ran_any=0
for step in swift-build go-perf swift-perf; do
  if ! wanted "$step"; then
    skip "$step" "$(skip_reason "$step")"
  elif ! on_mac; then
    skip "$step" "not macOS"
    failed+=("$step (needs macOS)")
  else
    ran_any=1
  fi
done
[[ $ran_any -eq 0 ]] && checks_finish

perf_log="$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl"
perf_commit="$(git rev-parse HEAD)"

# perf_dirty prints 1 when the tree has changes the commit does not hold.
perf_dirty() {
  [[ -n "$(git status --porcelain --untracked-files=no)" ]] && echo 1
  return 0
}

# go_perf runs the timing tests at full size, alone, through test.sh (which
# owns the Go settings): -p 1 runs one package at a time, and verify mode is
# off so no commit rebuilds a cache. Each figure goes to the history file the
# report reads.
go_perf() {
  env -u PROVENENCIA_GRAPH_VERIFY PROVENENCIA_PERF=1 \
    PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" PROVENENCIA_PERF_DIRTY="$(perf_dirty)" \
    scripts/test.sh go -run 'Perf$' -p 1 -timeout 45m ./api/... ./core/...
}

# swift_perf runs the Swift timing tests, which test.sh swift-perf finds, on
# what swift-build built. test.sh hands the history variables to the test host.
swift_perf() {
  env PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" PROVENENCIA_PERF_DIRTY="$(perf_dirty)" \
    scripts/test.sh swift-perf
}

# cpu_busy prints the Mac's CPU use now, in whole percent, over a one-second
# sample (top's second sample; its first covers the time since boot). The
# load average would lag a minute behind a run that just ended, such as the
# gate's own test suites. Prints nothing when top cannot be read.
cpu_busy() {
  top -l 2 -s 1 -n 0 2>/dev/null \
    | awk '/^CPU usage/ { idle = $(NF - 1) } END { if (idle != "") { sub(/%/, "", idle); printf "%d\n", 100 - idle + 0.5 } }'
}

# wait_for_idle <step> returns 0 once CPU use is at or under half, checking every
# 5 seconds for up to a minute. A busy Mac misses budgets the code meets.
# When top cannot be read it does not wait.
wait_for_idle() {
  local name="$1" busy start=$SECONDS tick
  while :; do
    tick=$SECONDS
    busy="$(cpu_busy)"
    [[ -z "$busy" || "$busy" -le 50 ]] && return 0
    if [[ $((SECONDS - start)) -ge 60 ]]; then
      echo "$name: the Mac is busy (CPU $busy% after waiting $((SECONDS - start))s); something else is running. Ask the user before running perf again."
      return 1
    fi
    [[ $tick -eq $start ]] && echo "$name: the Mac is busy (CPU $busy%); waiting up to 60s for it to settle"
    sleep $((5 - (SECONDS - tick) > 0 ? 5 - (SECONDS - tick) : 0))
  done
}

# perf_step <name> <fn> runs one timing step once the Mac is idle. A busy Mac
# misses budgets the code meets, so it skips only this step and fails it.
perf_step() {
  local name="$1" fn="$2" busy
  if ! wait_for_idle "$name"; then
    skip "$name" "the Mac is busy"
    failed+=("$name (Mac busy)")
    return
  fi
  run "$name" "$fn"
  # Something that started during the run can miss a budget too: say so.
  if [[ " ${failed[*]-} " == *" $name "* ]]; then
    busy="$(cpu_busy)"
    if [[ -n "$busy" && "$busy" -gt 50 ]]; then
      echo "$name: the Mac is busy (CPU $busy% after the run); something else is running. Ask the user before running perf again."
    fi
  fi
}

if wanted swift-build; then run swift-build scripts/test.sh swift-build; fi
if wanted go-perf; then perf_step go-perf go_perf; fi
if wanted swift-perf; then
  if [[ " ${failed[*]-} " == *" swift-build "* ]]; then
    skip swift-perf "swift-build failed"
    failed+=("swift-perf (swift-build failed)")
  else
    perf_step swift-perf swift_perf
  fi
fi
python3 scripts/perf-report.py --log "$perf_log" --commit "$perf_commit" --base "$base"
checks_finish
