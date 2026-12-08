#!/usr/bin/env bash
# =============================================================================
# test-choose-runners.sh
#
# Purpose:  Run choose-runners/choose-runners.sh with every mode combination
#           that matters and check its outputs. Runs locally and in CI.
# Usage:    bash .github/scripts/test-choose-runners.sh
# =============================================================================
set -uo pipefail

script="$(cd "$(dirname "$0")/../.." && pwd)/choose-runners/choose-runners.sh"
failures=0

# check <description> <expected exit> <expected runners> <expected primary> <VAR=value>...
check() {
  local description="$1" expected_exit="$2" expected_runners="$3" expected_primary="$4"
  shift 4
  local output summary code runners primary
  output=$(mktemp)
  summary=$(mktemp)
  env -i PATH="$PATH" GITHUB_OUTPUT="$output" GITHUB_STEP_SUMMARY="$summary" \
    LINUX_RUNNER=ubuntu-latest WINDOWS_RUNNER=windows-latest MACOS_RUNNER=macos-latest \
    "$@" bash "$script" > /dev/null 2>&1
  code=$?
  runners=$(sed -n 's/^runners=//p' "$output")
  primary=$(sed -n 's/^primary=//p' "$output")
  if [ "$code" = "$expected_exit" ] && [ "$runners" = "$expected_runners" ] && [ "$primary" = "$expected_primary" ]; then
    echo "PASS ${description}"
  else
    echo "FAIL ${description}: exit=${code} runners=${runners} primary=${primary}"
    failures=$((failures + 1))
  fi
  rm -f "$output" "$summary"
}

defaults=(LINUX_MODE=always WINDOWS_MODE=always MACOS_MODE=main)
check "pull request, defaults" 0 '["ubuntu-latest","windows-latest"]' ubuntu-latest EVENT=pull_request "${defaults[@]}"
check "push, defaults" 0 '["ubuntu-latest","windows-latest","macos-latest"]' ubuntu-latest EVENT=push "${defaults[@]}"
check "manual run, defaults" 0 '["ubuntu-latest","windows-latest","macos-latest"]' ubuntu-latest EVENT=workflow_dispatch "${defaults[@]}"
check "automatic CI without optional macOS" 0 '["ubuntu-latest","windows-latest"]' ubuntu-latest EVENT=push LINUX_MODE=always WINDOWS_MODE=always MACOS_MODE=off
check "manual CI without optional macOS" 0 '["ubuntu-latest","windows-latest"]' ubuntu-latest EVENT=workflow_dispatch LINUX_MODE=always WINDOWS_MODE=always MACOS_MODE=off
check "manual CI with optional macOS" 0 '["ubuntu-latest","windows-latest","macos-latest"]' ubuntu-latest EVENT=workflow_dispatch LINUX_MODE=always WINDOWS_MODE=always MACOS_MODE=always
check "pull request, Linux off" 0 '["windows-latest"]' windows-latest EVENT=pull_request LINUX_MODE=off WINDOWS_MODE=always MACOS_MODE=main
check "pull request, macOS always" 0 '["ubuntu-latest","windows-latest","macos-latest"]' ubuntu-latest EVENT=pull_request LINUX_MODE=always WINDOWS_MODE=always MACOS_MODE=always
check "push, only macOS" 0 '["macos-latest"]' macos-latest EVENT=push LINUX_MODE=off WINDOWS_MODE=off MACOS_MODE=main
check "everything off" 0 '[]' '' EVENT=push LINUX_MODE=off WINDOWS_MODE=off MACOS_MODE=off
check "invalid mode fails" 1 '' '' EVENT=pull_request LINUX_MODE=sometimes WINDOWS_MODE=always MACOS_MODE=main
check "custom runner label" 0 '["ubuntu-24.04"]' ubuntu-24.04 EVENT=push LINUX_MODE=always WINDOWS_MODE=off MACOS_MODE=off LINUX_RUNNER=ubuntu-24.04
check "unsafe runner label fails" 1 '' '' EVENT=push LINUX_MODE=always WINDOWS_MODE=off MACOS_MODE=off 'LINUX_RUNNER=x"];evil'

if [ "$failures" -ne 0 ]; then
  echo "::error::${failures} choose-runners case(s) failed"
  exit 1
fi
echo "All choose-runners cases passed."
