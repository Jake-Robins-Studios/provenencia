#!/usr/bin/env bash
# The time budgets: the only place one is checked. Every Go test whose top-level
# name ends in Perf, at full size, one package at a time, with
# PROVENENCIA_PERF=1 (core/perftest: the median of 7 runs, and of 21 when the
# first median is over). Mac only, and the Mac should be idle: about 7 minutes.
# gate.sh runs it right after lint.sh, before the test suites, and only when
# the branch could move a budget.
#
#   scripts/perf.sh [--base <ref>]
#
# --base  the commit perf-report.py compares each figure with (default:
#         merge-base with origin/main)
#
# Each figure is appended to provenencia-perf.jsonl in the repository's git
# directory, and scripts/perf-report.py prints it beside the figure on main.
# Before go-perf it waits for the Mac to settle: CPU use at or under half,
# checked every 5 seconds for up to a minute. Still busy after that, go-perf
# does not run and fails with a "the Mac is busy" line: something else is
# running, so the orchestrator asks the user before it runs perf again.
# Exit 0 only when every budget holds; the last line is "perf: PASS".
set -uo pipefail
CHECKS_NAME=perf
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"
checks_args "$@"
checks_no_args

if ! on_mac; then
  skip go-perf "not macOS"
  failed+=("go-perf (needs macOS)")
  checks_finish
fi

perf_log="$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl"
perf_commit="$(git rev-parse HEAD)"

# go_perf runs the timing tests at full size, alone, through test.sh (which
# owns the Go settings): -p 1 runs one package at a time, and verify mode is
# off so no commit rebuilds a cache. Each figure goes to the history file the
# report reads.
go_perf() {
  local dirty=()
  [[ -n "$(git status --porcelain --untracked-files=no)" ]] && dirty=(PROVENENCIA_PERF_DIRTY=1)
  env -u PROVENENCIA_GRAPH_VERIFY PROVENENCIA_PERF=1 \
    PROVENENCIA_PERF_LOG="$perf_log" PROVENENCIA_PERF_COMMIT="$perf_commit" ${dirty[@]+"${dirty[@]}"} \
    scripts/test.sh go -run 'Perf$' -p 1 -timeout 45m ./api/... ./core/...
}

# cpu_busy prints the Mac's CPU use now, in whole percent, over a one-second
# sample (top's second sample; its first covers the time since boot). The
# load average would lag a minute behind a run that just ended, such as the
# gate's own test suites. Prints nothing when top cannot be read.
cpu_busy() {
  top -l 2 -s 1 -n 0 2>/dev/null \
    | awk '/^CPU usage/ { idle = $(NF - 1) } END { if (idle != "") { sub(/%/, "", idle); printf "%d\n", 100 - idle + 0.5 } }'
}

# wait_for_idle returns 0 once CPU use is at or under half, checking every
# 5 seconds for up to a minute. A busy Mac misses budgets the code meets.
# When top cannot be read it does not wait.
wait_for_idle() {
  local busy start=$SECONDS tick
  while :; do
    tick=$SECONDS
    busy="$(cpu_busy)"
    [[ -z "$busy" || "$busy" -le 50 ]] && return 0
    if [[ $((SECONDS - start)) -ge 60 ]]; then
      echo "go-perf: the Mac is busy (CPU $busy% after waiting $((SECONDS - start))s); something else is running. Ask the user before running perf again."
      return 1
    fi
    [[ $tick -eq $start ]] && echo "go-perf: the Mac is busy (CPU $busy%); waiting up to 60s for it to settle"
    sleep $((5 - (SECONDS - tick) > 0 ? 5 - (SECONDS - tick) : 0))
  done
}

if ! wait_for_idle; then
  skip go-perf "the Mac is busy"
  failed+=("go-perf (Mac busy)")
  checks_finish
fi
run go-perf go_perf
# Something that started during the run can miss a budget too: say so.
if [[ " ${failed[*]-} " == *" go-perf "* ]]; then
  busy="$(cpu_busy)"
  if [[ -n "$busy" && "$busy" -gt 50 ]]; then
    echo "go-perf: the Mac is busy (CPU $busy% after the run); something else is running. Ask the user before running perf again."
  fi
fi
python3 scripts/perf-report.py --log "$perf_log" --commit "$perf_commit" --base "$base"
checks_finish
