#!/usr/bin/env bash
# =============================================================================
# parse-tag.sh
#
# Purpose:  Validate the release tag, package files and publishing inputs.
# Used by:  action.yml; receives the step environment variables.
# =============================================================================
set -euo pipefail

if [[ "$DRY_RUN" != "true" && "$DRY_RUN" != "false" ]]; then
  echo "::error::Input dry-run must be 'true' or 'false', not '${DRY_RUN}'"
  exit 1
fi
if [[ "$TAG" != */v* ]]; then
  echo "::error::Tag '${TAG}' is not <PackageId>/v<semver>"
  exit 1
fi
package="${TAG%/v*}"
version="${TAG##*/v}"
if [[ ! "$package" =~ $PACKAGE_PATTERN ]]; then
  echo "::error::'${package}' does not match the package pattern ${PACKAGE_PATTERN}"
  exit 1
fi
# Build metadata is deliberately excluded: NuGet removes it from package names.
number='(0|[1-9][0-9]*)'
identifier='(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)'
semver="^${number}\\.${number}\\.${number}(-${identifier}(\\.${identifier})*)?$"
if [[ ! "$version" =~ $semver ]]; then
  echo "::error::'${version}' must be major.minor.patch with an optional SemVer prerelease, without build metadata or leading zeros in numeric identifiers"
  exit 1
fi
project="${SOURCE_DIRECTORY}/${package}/${package}.csproj"
changelog="${SOURCE_DIRECTORY}/${package}/CHANGELOG.md"
for file in "$project" "$changelog"; do
  if [ ! -f "$file" ]; then
    echo "::error::Package '${package}' has no ${file}"
    exit 1
  fi
done
if [[ "$DRY_RUN" == "false" && -z "$NUGET_USER" ]]; then
  echo "::error::Input nuget-user is required to publish"
  exit 1
fi
{
  echo "package=${package}"
  echo "version=${version}"
  echo "project=${project}"
  echo "changelog=${changelog}"
} >> "$GITHUB_OUTPUT"
