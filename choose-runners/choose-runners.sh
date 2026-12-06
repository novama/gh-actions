#!/usr/bin/env bash
# =============================================================================
# choose-runners.sh
#
# Purpose:  The logic of the Choose Runners action, kept in a file so that
#           the shellcheck linter covers it and tests can run it outside
#           GitHub Actions.
# Inputs:   EVENT, LINUX_MODE, WINDOWS_MODE, MACOS_MODE, LINUX_RUNNER,
#           WINDOWS_RUNNER, MACOS_RUNNER (environment variables).
# Outputs:  runners, count and primary, appended to $GITHUB_OUTPUT; one line
#           appended to $GITHUB_STEP_SUMMARY.
# =============================================================================
set -euo pipefail

# enabled <os> <mode>: succeeds when the OS runs for this event.
enabled() {
  case "$2" in
    always) return 0 ;;
    main) [ "$EVENT" != "pull_request" ] ;;
    off) return 1 ;;
    *)
      echo "::error::The ${1} mode must be always, main or off, not '${2}'"
      exit 1
      ;;
  esac
}

runners=()
if enabled linux "$LINUX_MODE"; then runners+=("$LINUX_RUNNER"); fi
if enabled windows "$WINDOWS_MODE"; then runners+=("$WINDOWS_RUNNER"); fi
if enabled macos "$MACOS_MODE"; then runners+=("$MACOS_RUNNER"); fi

# ${runners[@]+...} keeps an empty list valid under set -u in bash 3.2 (macOS).
for runner in ${runners[@]+"${runners[@]}"}; do
  if [[ ! "$runner" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "::error::Runner label '${runner}' may contain only letters, digits, '.', '_' and '-'"
    exit 1
  fi
done

if [ "${#runners[@]}" -eq 0 ]; then
  echo "::warning::Every operating system is turned off for this run; nothing is built or tested."
  json='[]'
  primary=''
else
  json=$(printf '"%s",' "${runners[@]}")
  json="[${json%,}]"
  primary="${runners[0]}"
fi

{
  echo "runners=${json}"
  echo "count=${#runners[@]}"
  echo "primary=${primary}"
} >> "$GITHUB_OUTPUT"

echo "Runs on: ${runners[*]:-nothing} (event: ${EVENT})" >> "$GITHUB_STEP_SUMMARY"
