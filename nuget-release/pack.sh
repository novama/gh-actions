#!/usr/bin/env bash
# =============================================================================
# pack.sh
#
# Purpose:  Pack the selected project and verify its package version.
# Used by:  action.yml; receives the step environment variables.
# =============================================================================
set -euo pipefail

rm -rf release-artifacts
dotnet pack "$PROJECT" -c Release --no-build -o release-artifacts
expected="release-artifacts/${PACKAGE}.${VERSION}.nupkg"
if [ ! -f "$expected" ]; then
  echo "::error::Expected ${expected}; the build produced:"
  ls release-artifacts
  exit 1
fi
