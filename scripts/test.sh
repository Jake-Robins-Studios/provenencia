#!/usr/bin/env bash
# The test suites, and the one way to run a targeted test: every Go and Swift
# test run goes through this script, so each gets the tags and environment the
# suites need (CGO, fts5, PROVENENCIA_NO_SYNC, the Xcode project and signing).
#
#   scripts/test.sh [--base <ref>]                 every suite (gate.sh runs this)
#   scripts/test.sh go [--verify] [packages] [go test flags]   go test, foreground
#   scripts/test.sh swift [xcodebuild args]        xcodebuild test, foreground
#
# Targeted runs:
#   scripts/test.sh go ./core/search -run 'TestMatchFields'
#   scripts/test.sh go --verify ./core/writes
#   scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests
# Write packages as ./core/<pkg> (an import path is refused): `go` with no
# ./ argument runs ./api/... ./core/.... --verify, anywhere after `go`, adds
# PROVENENCIA_GRAPH_VERIFY=1. `swift` with no -only-testing runs
# ProvenenciaTests. The Go settings live in lib/checks.sh (go_env, go_tags).
#
# One run at a time: the suites share one Xcode build and one Mac. Suite mode
# runs its own Go suites and the Xcode tests together; a targeted Go run is
# fine beside it, another whole-package or ./... run is not.
#
# Suites (macOS for the last three; elsewhere xcode-test fails, so a PR is not
# checked without it). go-test, go-verify and xcode-test run side by side, and
# their lines print in this order once all three end; the last two read
# xcode-test's build, so they run after it:
#   go-test            go test -tags fts5 ./api/... ./core/.... When the
#                      branch changes no Go code (api/, core/ but
#                      core/version.go, go.mod, go.sum) and neither this script
#                      nor lib/checks.sh, it and go-verify run only the packages
#                      whose tests read a file the branch changed (the Swift
#                      files api/ffi checks, a doc, VERSION), and are skipped
#                      when there are none (lib/checks.sh go_reader_packages).
#   go-verify          the same with PROVENENCIA_GRAPH_VERIFY=1: every commit
#                      compares each loaded cache with the catalog, and a
#                      mismatch fails the write. Every timing test (a top-level
#                      name ending in Perf) runs on its small fixture and checks
#                      no time.
#   xcode-test         xcodebuild test (ProvenenciaTests). Not run in CI. The
#                      Swift files this branch changes are touched first, so an
#                      incremental build recompiles them and prints their
#                      warnings.
#   swift-warnings     no Swift compiler warning in xcode-test's build output.
#                      main builds with none, so any warning here is the branch's.
#   localizable-built  the strings lint again, after xcode-test's build: Xcode's
#                      string extraction rewrites Localizable.xcstrings while it
#                      builds, so a key it adds (an empty "" from a `= ""`
#                      default) shows only now.
#
# Suite mode exits 0 only when every suite passes; the last line is "test: PASS".
set -uo pipefail
CHECKS_NAME=test
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"

go_test() {
  local verify=() args=() arg has_pkg=0
  for arg in "$@"; do
    case "$arg" in
      --verify) verify=(PROVENENCIA_GRAPH_VERIFY=1) ;;
      ./*) has_pkg=1; args+=("$arg") ;;
      github.com/*)
        echo "test: write packages as ./core/<pkg>, not $arg" >&2; return 2 ;;
      *) args+=("$arg") ;;
    esac
  done
  [[ $has_pkg -eq 0 ]] && args+=(./api/... ./core/...)
  env "${go_env[@]}" ${verify[@]+"${verify[@]}"} go test "${go_tags[@]}" "${args[@]}"
}

swift_test() {
  local arg only=0
  for arg in "$@"; do [[ "$arg" == -only-testing:* ]] && only=1; done
  [[ $only -eq 0 ]] && set -- -only-testing:ProvenenciaTests "$@"
  NSUnbufferedIO=YES xcodebuild test \
    -project macos/Provenencia.xcodeproj \
    -scheme Provenencia \
    -destination 'platform=macOS' \
    CODE_SIGNING_ALLOWED=NO "$@"
}

# A targeted run passes its arguments straight through: no --base, no logs.
case "${1-}" in
  go) shift; go_test "$@"; exit $? ;;
  swift) shift; swift_test "$@"; exit $? ;;
esac
checks_args "$@"
if [[ ${#rest[@]} -gt 0 ]]; then
  echo "test: unknown argument ${rest[0]} (go, swift, or none for every suite; see $0 --help)" >&2
  exit 2
fi

xcode_test() {
  local files
  files="$(changed 'macos/*.swift')"
  # shellcheck disable=SC2086
  [[ -n "$files" ]] && touch $files
  swift_test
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

if go_changed scripts/test.sh scripts/lib/checks.sh; then
  run_bg go-test   go_test
  run_bg go-verify go_test --verify
else
  read_pkgs=()
  if ! readers="$(go_reader_packages)"; then
    # A lookup that fails must not read as "nothing to run": run everything.
    echo "go: could not list the packages whose tests read a changed file; running every package"
    readers="./api/... ./core/..."
  fi
  for pkg in $readers; do read_pkgs+=("$pkg"); done
  if [[ ${#read_pkgs[@]} -gt 0 ]]; then
    echo "go: no Go change; running the packages whose tests read a changed file: ${read_pkgs[*]}"
    run_bg go-test   go_test "${read_pkgs[@]}"
    run_bg go-verify go_test --verify "${read_pkgs[@]}"
  else
    skip go-test   "no Go change, and no Go test reads a changed file"
    skip go-verify "no Go change, and no Go test reads a changed file"
  fi
fi
if on_mac; then
  run_bg xcode-test     xcode_test
  wait_bg
  run swift-warnings    swift_warnings
  run localizable-built python3 scripts/check-localizable-xcstrings.py
else
  wait_bg
  skip xcode-test "not macOS"
  skip swift-warnings "not macOS"
  failed+=("xcode-test (needs macOS)")
fi
checks_finish
