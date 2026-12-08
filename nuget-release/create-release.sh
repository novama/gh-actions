#!/usr/bin/env bash
# =============================================================================
# Create Release
#
# Purpose:  Create a GitHub release or recover a partial upload without replacing
#           existing assets. A rerun must reproduce identical package contents.
# Used by:  action.yml after NuGet push; TAG, PACKAGE, VERSION,
#           GITHUB_REPOSITORY and GH_TOKEN are supplied by the step.
# =============================================================================
set -euo pipefail
action_directory="$(cd "$(dirname "$0")" && pwd)"

test -f "release-artifacts/${PACKAGE}.${VERSION}.nupkg"
shopt -s nullglob
packages=(release-artifacts/*.nupkg release-artifacts/*.snupkg)
scratch=$(mktemp -d)
cleanup() {
  if [[ -n "$scratch" && -d "$scratch" && "$scratch" != / ]]; then
    rm -rf -- "$scratch"
  fi
}
trap cleanup EXIT

# Only a confirmed 404 means there is no release. Authentication and network
# failures must stop the job rather than fall through to a write.
endpoint="repos/${GITHUB_REPOSITORY}/releases/tags/${TAG//\//%2F}"
if ! gh api "$endpoint" --jq '"draft=\(.draft)\nimmutable=\(.immutable // false)\n" + ([.assets[].name] | join("\n"))' \
    > "$scratch/state" 2> "$scratch/error"; then
  if ! grep -q '(HTTP 404)' "$scratch/error"; then
    cat "$scratch/error" >&2
    exit 1
  fi
  prerelease=()
  if [[ "$VERSION" == *-* ]]; then prerelease=(--prerelease); fi
  gh release create "$TAG" "${packages[@]}" --repo "$GITHUB_REPOSITORY" \
    --verify-tag --title "${PACKAGE} ${VERSION}" --notes-file release-notes.md \
    ${prerelease[@]+"${prerelease[@]}"}
  exit 0
fi

if grep -Fxq 'draft=true' "$scratch/state"; then
  echo '::error::The existing release is a draft; review and publish it manually before rerunning.'
  exit 1
fi
if ! grep -Fxq 'draft=false' "$scratch/state"; then
  echo '::error::GitHub returned an unexpected release state.'
  exit 1
fi

missing=()
for artifact in "${packages[@]}"; do
  name=$(basename "$artifact")
  if grep -Fxq "$name" "$scratch/state"; then
    gh release download "$TAG" --repo "$GITHUB_REPOSITORY" \
      --pattern "$name" --dir "$scratch"
    if ! python3 "$action_directory/compare-packages.py" "$artifact" "$scratch/$name"; then
      echo "::error::Existing release asset ${name} has different contents; no assets were changed. Reuse the original packages or publish a new version."
      exit 1
    fi
  else
    missing+=("$artifact")
  fi
done

if [[ "${#missing[@]}" -gt 0 ]]; then
  if grep -Fxq 'immutable=true' "$scratch/state"; then
    echo '::error::The immutable release is missing expected assets; publish a new version.'
    exit 1
  fi
  # Validate all present assets before uploading any missing ones. No --clobber:
  # if another run uploads concurrently, GitHub rejects the duplicate safely.
  gh release upload "$TAG" "${missing[@]}" --repo "$GITHUB_REPOSITORY"
fi
echo "::notice::Release ${TAG} verified; existing assets and notes were preserved."
