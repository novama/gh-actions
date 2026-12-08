#!/usr/bin/env bash
# =============================================================================
# check-inputs.sh
#
# Purpose:  Validate build switches, Homebrew packages and test timeout.
# Used by:  action.yml; receives the step environment variables.
# =============================================================================
set -euo pipefail

for pair in "test=${TEST}" "pack=${PACK}" "cache=${CACHE}"; do
  value="${pair#*=}"
  if [[ "$value" != "true" && "$value" != "false" ]]; then
    echo "::error::Input ${pair%%=*} must be 'true' or 'false', not '${value}'"
    exit 1
  fi
done
if [[ -n "$BREW_PACKAGES" && ! "$BREW_PACKAGES" =~ ^[A-Za-z0-9@._+/\ -]+$ ]]; then
  echo "::error::macos-brew-packages may contain only package names separated by spaces"
  exit 1
fi
if [[ -n "$TEST_TIMEOUT" && ! "$TEST_TIMEOUT" =~ ^[0-9]+(\.[0-9]+)?[smh]$ ]]; then
  echo "::error::test-timeout must be a number followed by s, m or h (such as 10m), not '${TEST_TIMEOUT}'"
  exit 1
fi
