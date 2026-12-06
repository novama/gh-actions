# .NET Build

Builds and tests a .NET repository that follows the `dotnet-conventions` skill (SDK pinned in
`global.json`, central package management with lock files, Release builds), and optionally packs
the packages and uploads them as a workflow artifact. It does not check out the repository.

Steps: set up the SDK from `global.json`, install Homebrew packages on macOS when asked,
`dotnet restore --locked-mode`, `dotnet build -c Release`, `dotnet test -c Release`, and with
`pack: 'true'` `dotnet pack` into `artifacts/` plus an upload and a list in the run summary.

## Usage

```yaml
jobs:
  build:
    runs-on: ${{ matrix.os }}
    permissions:
      contents: read
    timeout-minutes: 15
    strategy:
      fail-fast: false
      matrix:
        os: [ubuntu-latest, windows-latest]
    steps:
      - uses: actions/checkout@<commit-sha> # v7.0.1
        with:
          fetch-depth: 0 # MinVer needs the history and tags
          persist-credentials: false

      - uses: novama/gh-actions/dotnet-build@v1
        with:
          test-timeout: 10m
          pack: ${{ matrix.os == 'ubuntu-latest' }}
```

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `working-directory` | no | `.` | Directory with `global.json` and the solution |
| `macos-brew-packages` | no | `''` | Space-separated Homebrew packages installed on macOS runners first (native libraries the tests load) |
| `test` | no | `'true'` | `'false'` skips `dotnet test` (a release job that tests elsewhere) |
| `test-timeout` | no | `''` | Longest time `dotnet test` may run (`10m`, `90s`, `1h`). A hung test then fails the step in that time instead of holding the job until its own timeout. Empty: no limit |
| `pack` | no | `'false'` | `'true'` packs into `artifacts/` and uploads it |
| `artifact-name` | no | `packages` | Name of the uploaded artifact |
| `artifact-retention-days` | no | `'7'` | Days GitHub keeps the artifact |

## Outputs

| Output | Description |
| --- | --- |
| `artifacts-path` | Absolute path of the packed `.nupkg` and `.snupkg` files; empty when `pack` is `'false'` |

## Permissions and secrets

The calling job needs `contents: read`. No secrets. Repositories that restore from a private feed
pass its credentials to the job as environment variables that their `nuget.config` reads.

## Limitations

- Restore runs in locked mode: every project needs a committed `packages.lock.json`.
- Projects that use MinVer need the checkout's full history (`fetch-depth: 0`).
- `test-timeout` uses the `--timeout` option of Microsoft.Testing.Platform, so the repository's
  `global.json` must select that test runner (`"test": { "runner": "Microsoft.Testing.Platform" }`).
