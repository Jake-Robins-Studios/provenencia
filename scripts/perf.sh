#!/usr/bin/env bash
# The time budgets: the only place one is checked. Every Go test whose top-level
# name ends in Perf, at full size, one package at a time, with
# PROVENENCIA_PERF=1 (core/perftest: the median of 7 runs, and of 21 when the
# first median is over). Mac only, and the Mac should be idle: about 7 minutes.
# gate.sh runs it last, and only when the branch could move a budget.
#
#   scripts/perf.sh [--base <ref>]
#
# --base  the commit perf-report.py compares each figure with (default:
#         merge-base with origin/main)
#
# Each figure is appended to provenencia-perf.jsonl in the repository's git
# directory, and scripts/perf-report.py prints it beside the figure on main.
# A failure with the one-minute load average above half the cores says the Mac
# was busy. Exit 0 only when every budget holds; the last line is "perf: PASS".
set -uo pipefail
CHECKS_NAME=perf
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"
checks_args "$@"
if [[ ${#rest[@]} -gt 0 ]]; then
  [[ "${rest[0]}" == -h || "${rest[0]}" == --help ]] && { awk 'NR > 1 && /^set -uo pipefail/ { exit } NR > 1' "$0"; exit 0; }
  echo "perf: unknown argument ${rest[0]}" >&2; exit 2
fi

if ! on_mac; then
  skip go-perf "not macOS"
  failed+=("go-perf (needs macOS)")
  checks_finish
fi

perf_log="$(git rev-parse --path-format=absolute --git-common-dir)/provenencia-perf.jsonl"
perf_commit="$(git rev-parse HEAD)"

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

# A busy Mac misses budgets the code meets: read the load before go-perf, so a
# failure can say so. When either read fails, no line is printed.
load="$(sysctl -n vm.loadavg 2>/dev/null | awk '{ print $2 }')"
cores="$(sysctl -n hw.logicalcpu 2>/dev/null)"
run go-perf go_perf
if [[ " ${failed[*]-} " == *" go-perf "* && -n "$load" && -n "$cores" ]] \
  && awk -v l="$load" -v c="$cores" 'BEGIN { exit !(l > c / 2) }'; then
  echo "go-perf: the Mac was busy (load $load on $cores cores); run it again when it is idle"
fi
python3 scripts/perf-report.py --log "$perf_log" --commit "$perf_commit" --base "$base"
checks_finish
