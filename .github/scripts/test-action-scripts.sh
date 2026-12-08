#!/usr/bin/env bash
# =============================================================================
# Test Action Scripts
#
# Purpose:  Exercise build validation and release failures without credentials,
#           network access or publishing. The dotnet stub controls pack results.
# Usage:    bash .github/scripts/test-action-scripts.sh
# =============================================================================
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
scratch=$(mktemp -d)
cleanup() {
  # Only remove the exact temporary directory created by this test.
  if [[ -n "$scratch" && -d "$scratch" && "$scratch" != / ]]; then
    rm -rf -- "$scratch"
  fi
}
trap cleanup EXIT
cd "$scratch"
mkdir -p src/Sample bin
touch src/Sample/Sample.csproj
cat > src/Sample/CHANGELOG.md <<'EOF'
# Changelog
## [Unreleased]
## [1.1.0-rc.1]
Preview notes.
## [1.0.0]
Stable notes.
## [0.9.0]
Older notes.
EOF

export GITHUB_OUTPUT="$scratch/output" GITHUB_STEP_SUMMARY="$scratch/summary"
export TEST=true PACK=false CACHE=false BREW_PACKAGES='' TEST_TIMEOUT=''
export TAG=Sample/v1.0.0 PACKAGE_PATTERN='^[A-Za-z][A-Za-z0-9]*(\.[A-Za-z0-9]+)*$'
export SOURCE_DIRECTORY=src NUGET_USER='' DRY_RUN=true
failures=0
cases=0
check() {
  local description="$1" expected="$2" code=0
  shift 2
  : > "$GITHUB_OUTPUT"
  "$@" > "$scratch/log" 2>&1 || code=$?
  cases=$((cases + 1))
  if [[ "$code" == "$expected" ]]; then
    echo "PASS $description"
  else
    echo "FAIL $description: expected $expected, got $code"
    cat "$scratch/log"
    failures=$((failures + 1))
  fi
}
build="$root/dotnet-build/check-inputs.sh"
parse="$root/nuget-release/parse-tag.sh"
notes="$root/nuget-release/extract-notes.sh"
pack="$root/nuget-release/pack.sh"

check 'default build inputs' 0 bash "$build"
check 'disabled tests and packing enabled' 0 env TEST=false PACK=true bash "$build"
check 'valid timeout and Homebrew packages' 0 env TEST_TIMEOUT=1.5m BREW_PACKAGES='jq openssl@3' bash "$build"
check 'invalid test switch' 1 env TEST=yes bash "$build"
check 'invalid pack switch' 1 env PACK=yes bash "$build"
check 'caching enabled' 0 env CACHE=true bash "$build"
check 'invalid cache switch' 1 env CACHE=yes bash "$build"
check 'invalid timeout' 1 env TEST_TIMEOUT=forever bash "$build"
check 'shell metacharacters in Homebrew input' 1 env 'BREW_PACKAGES=jq; echo unsafe' bash "$build"

check 'stable tag in dry run' 0 bash "$parse"
grep -Fxq 'package=Sample' "$GITHUB_OUTPUT"
grep -Fxq 'version=1.0.0' "$GITHUB_OUTPUT"
grep -Fxq 'project=src/Sample/Sample.csproj' "$GITHUB_OUTPUT"
check 'prerelease tag' 0 env TAG=Sample/v1.1.0-rc.1 bash "$parse"
grep -Fxq 'version=1.1.0-rc.1' "$GITHUB_OUTPUT"
check 'publish with account' 0 env DRY_RUN=false NUGET_USER=sample bash "$parse"
check 'publish without account' 1 env DRY_RUN=false bash "$parse"
check 'invalid dry-run switch' 1 env DRY_RUN=yes bash "$parse"
check 'tag without package separator' 1 env TAG=v1.0.0 bash "$parse"
check 'invalid version' 1 env TAG=Sample/v1.0 bash "$parse"
for version in 01.0.0 1.02.0 1.0.03 1.0.0-alpha..1 1.0.0-alpha. 1.0.0-.alpha 1.0.0-01 1.0.0-rc.01 1.0.0+build.1; do
  check "reject invalid or unsupported version $version" 1 env TAG="Sample/v$version" bash "$parse"
done
for version in 0.0.0 1.0.0-0 1.0.0-rc.0 1.0.0-01alpha 1.0.0-alpha-1 1.0.0-rc.10; do
  check "accept version $version" 0 env TAG="Sample/v$version" bash "$parse"
done
check 'package outside allowed pattern' 1 env PACKAGE_PATTERN='^Contoso$' bash "$parse"
check 'missing project' 1 env TAG=Unknown/v1.0.0 bash "$parse"
mv src/Sample/CHANGELOG.md saved-changelog.md
check 'missing changelog' 1 bash "$parse"
mv saved-changelog.md src/Sample/CHANGELOG.md

export CHANGELOG=src/Sample/CHANGELOG.md VERSION=1.0.0
check 'stable release notes' 0 bash "$notes"
printf 'Stable notes.\n' > expected-notes.md
diff -u expected-notes.md release-notes.md
check 'prerelease notes' 0 env VERSION=1.1.0-rc.1 bash "$notes"
printf 'Preview notes.\n' > expected-notes.md
diff -u expected-notes.md release-notes.md
check 'missing release notes section' 1 env VERSION=2.0.0 bash "$notes"
printf '## [1.0.0]\n \n## [0.9.0]\nOlder notes.\n' > empty-changelog.md
check 'empty release notes section' 1 env CHANGELOG=empty-changelog.md bash "$notes"

# A stub keeps the package/version contract test independent of an installed SDK.
cat > bin/dotnet <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == pack && "$2" == src/Sample/Sample.csproj && "$3" == -c && "$4" == Release && "$5" == --no-build && "$6" == -o && "$7" == release-artifacts ]]
mkdir -p release-artifacts
touch "release-artifacts/Sample.${PACK_VERSION}.nupkg"
EOF
chmod +x bin/dotnet
export PATH="$scratch/bin:$PATH" PROJECT=src/Sample/Sample.csproj PACKAGE=Sample PACK_VERSION=1.0.0
check 'matching package version' 0 bash "$pack"
check 'mismatching package version' 1 env PACK_VERSION=9.9.9 bash "$pack"
test ! -f release-artifacts/Sample.1.0.0.nupkg
check 'prerelease package version' 0 env VERSION=1.1.0-rc.1 PACK_VERSION=1.1.0-rc.1 bash "$pack"

if [[ "$failures" != 0 ]]; then
  echo "::error::${failures} action script case(s) failed"
  exit 1
fi
echo "All ${cases} action script cases passed."
