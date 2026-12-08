#!/usr/bin/env bash
# =============================================================================
# Test Release Recovery
#
# Purpose:  Exercise release creation and recovery against a fake GitHub CLI.
#           No network, authentication or remote writes are used.
# Usage:    bash .github/scripts/test-release-recovery.sh
# =============================================================================
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
scratch=$(mktemp -d)
cleanup() {
  if [[ -n "$scratch" && -d "$scratch" && "$scratch" != / ]]; then
    rm -rf -- "$scratch"
  fi
}
trap cleanup EXIT
cd "$scratch"
mkdir -p bin remote release-artifacts
python3 - <<'PY'
from zipfile import ZipFile
for extension in ('nupkg', 'snupkg'):
    with ZipFile(f'release-artifacts/Sample.1.0.0.{extension}', 'w') as package:
        package.writestr('lib/Sample.dll', b'package bytes')
PY
printf 'release notes\n' > release-notes.md
export TAG=Sample/v1.0.0 PACKAGE=Sample VERSION=1.0.0 GITHUB_REPOSITORY=example/test
export REMOTE="$scratch/remote" CALLS="$scratch/calls" SCENARIO=complete

cat > bin/gh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$CALLS"
case "$1:${2:-}" in
  api:*)
    if [[ "$SCENARIO" == new ]]; then
      echo 'gh: Not Found (HTTP 404)' >&2
      exit 1
    fi
    if [[ "$SCENARIO" == api-error ]]; then
      echo 'gh: Forbidden (HTTP 403)' >&2
      exit 1
    fi
    if [[ "$SCENARIO" == invalid-state ]]; then echo unexpected; exit 0; fi
    if [[ "$SCENARIO" == draft ]]; then echo draft=true; else echo draft=false; fi
    if [[ "$SCENARIO" == immutable ]]; then echo immutable=true; else echo immutable=false; fi
    for asset in "$REMOTE"/*; do
      if [[ -f "$asset" ]]; then basename "$asset"; fi
    done
    ;;
  release:download)
    if [[ "$SCENARIO" == download-error ]]; then exit 1; fi
    shift 3
    name='' destination=''
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        --repo) shift 2 ;;
        --pattern) name="$2"; shift 2 ;;
        --dir) destination="$2"; shift 2 ;;
        *) exit 1 ;;
      esac
    done
    cp "$REMOTE/$name" "$destination/$name"
    ;;
  release:upload)
    shift 3
    for argument in "$@"; do
      if [[ "$argument" == release-artifacts/* ]]; then cp "$argument" "$REMOTE/"; fi
    done
    if [[ "$SCENARIO" == upload-error ]]; then exit 1; fi
    ;;
  release:create) ;;
  *) echo "Unexpected gh call: $*" >&2; exit 1 ;;
esac
EOF
chmod +x bin/gh
export PATH="$scratch/bin:$PATH"
script="$root/nuget-release/create-release.sh"
failures=0
cases=0
check() {
  local description="$1" expected="$2" code=0
  : > "$CALLS"
  bash "$script" > "$scratch/log" 2>&1 || code=$?
  cases=$((cases + 1))
  if [[ "$code" == "$expected" ]]; then
    echo "PASS $description"
  else
    echo "FAIL $description: expected $expected, got $code"
    cat "$scratch/log"
    failures=$((failures + 1))
  fi
}
no_writes() {
  if grep -Eq '^release (create|upload)' "$CALLS"; then
    echo 'FAIL unexpected GitHub write'
    failures=$((failures + 1))
  fi
}

SCENARIO=new
check 'new release' 0
grep -q '^release create Sample/v1.0.0 ' "$CALLS"
grep -q -- '--verify-tag' "$CALLS"
grep -q 'repos/example/test/releases/tags/Sample%2Fv1.0.0' "$CALLS"

SCENARIO=api-error
check 'API failure does not create a release' 1
no_writes
SCENARIO=invalid-state
check 'unexpected API response fails safely' 1
no_writes
SCENARIO=draft
check 'draft requires manual review' 1
no_writes

cp release-artifacts/* "$REMOTE/"
SCENARIO=complete
check 'identical rerun is a no-op' 0
no_writes
python3 - <<'PY'
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
with ZipFile('remote/Sample.1.0.0.nupkg', 'w', compression=ZIP_DEFLATED) as package:
    info = ZipInfo('lib/Sample.dll', date_time=(2000, 1, 1, 0, 0, 0))
    package.writestr(info, b'package bytes', compress_type=ZIP_DEFLATED)
PY
check 'ZIP timestamps and compression differences are harmless' 0
no_writes
SCENARIO=immutable
check 'complete immutable release is a no-op' 0
no_writes

rm "$REMOTE/Sample.1.0.0.nupkg"
check 'immutable release cannot be repaired' 1
no_writes
SCENARIO=complete
check 'partial release uploads only missing asset' 0
grep -q '^release upload Sample/v1.0.0 release-artifacts/Sample.1.0.0.nupkg --repo example/test$' "$CALLS"
cmp release-artifacts/Sample.1.0.0.nupkg "$REMOTE/Sample.1.0.0.nupkg"

rm "$REMOTE/Sample.1.0.0.nupkg"
printf 'different bytes\n' > "$REMOTE/Sample.1.0.0.snupkg"
check 'mismatch prevents even earlier missing uploads' 1
no_writes
test ! -f "$REMOTE/Sample.1.0.0.nupkg"
cp release-artifacts/* "$REMOTE/"
SCENARIO=download-error
check 'failed download does not modify the release' 1
no_writes

rm "$REMOTE/Sample.1.0.0.nupkg"
SCENARIO=upload-error
check 'upload failure is reported' 1
SCENARIO=complete
check 'retry after interrupted upload succeeds' 0
no_writes

mv release-artifacts/Sample.1.0.0.nupkg release-artifacts/Sample.1.1.0-rc.1.nupkg
rm release-artifacts/Sample.1.0.0.snupkg
VERSION=1.1.0-rc.1 TAG=Sample/v1.1.0-rc.1 SCENARIO=new
check 'new prerelease is marked correctly' 0
grep -q -- '--prerelease' "$CALLS"
if [[ "$failures" != 0 ]]; then
  echo "::error::${failures} release recovery case(s) failed"
  exit 1
fi
echo "All ${cases} release recovery cases passed."
