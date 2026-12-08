#!/usr/bin/env bash
# =============================================================================
# extract-notes.sh
#
# Purpose:  Read the requested changelog section and reject empty notes.
# Used by:  action.yml; receives the step environment variables.
# =============================================================================
set -euo pipefail

# The section between "## [version]" and the next "## [" heading.
awk -v v="$VERSION" '
  index($0, "## [" v "]") == 1 { found=1; next }
  found && /^## \[/ { exit }
  found { print }
' "$CHANGELOG" > release-notes.md
if ! grep -q '[^[:space:]]' release-notes.md; then
  echo "::error::${CHANGELOG} has no section '## [${VERSION}]' with content"
  exit 1
fi
echo "::group::Release notes"
cat release-notes.md
echo "::endgroup::"
