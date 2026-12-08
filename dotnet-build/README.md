# .NET Build

Builds and tests a .NET repository with the SDK pinned in `global.json`, central package
management with lock files and Release builds, and optionally packs
the packages and uploads them as a workflow artifact. It does not check out the repository.

Steps: set up the SDK from `global.json`, install Homebrew packages on macOS when asked,
`dotnet restore --locked-mode`, `dotnet build -c Release`, `dotnet test -c Release`, and with
`pack: 'true'` `dotnet pack` into `artifacts/` plus an upload and a list in the run summary.

## Usage

Copy the complete [CI workflow](../examples/dotnet-library/ci.yml) to
`.github/workflows/ci.yml` in the consuming repository, then follow the
[consumer setup checklist](../docs/consumer-setup.md). The example selects runners,
checks out full history, builds and tests each selected OS, and packs once.
It includes the required permissions and pinned checkout dependency.

For publishing, use the complete [release workflow](../examples/dotnet-library/release.yml),
which builds and tests before calling `nuget-release`. Adjust the example's package
pattern and complete its Trusted Publishing setup before pushing a release tag.

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `working-directory` | no | `.` | Directory with `global.json` and the solution |
| `cache` | no | `'false'` | `'true'` enables NuGet global-packages caching, keyed by lock files under `working-directory` |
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

## Optional NuGet caching

Add `cache: 'true'` under this action's `with:` to enable the built-in
[`setup-dotnet` cache](https://github.com/actions/setup-dotnet#caching). The key uses
`<working-directory>/**/packages.lock.json`; `dotnet restore --locked-mode` still runs
on every invocation, including cache hits. Caching stays disabled by default.

For large runners, set `NUGET_PACKAGES` at the calling job level to a dedicated
directory such as `${{ github.workspace }}/.nuget/packages`, so all restore/build
steps and the setup action use the same folder. Never cache feed credentials.
Projects using SDK fallback folders may need
`<DisableImplicitNuGetFallbackFolder>true</DisableImplicitNuGetFallbackFolder>`.

Compare the setup, restore and total job durations on a cold run and subsequent
runs with unchanged lock files before enabling caching broadly. Cache transfer
overhead may outweigh restore savings for small projects. This repository's build
matrix exercises caching; release and example jobs also cover the uncached default.

## Limitations

- Restore runs in locked mode: every project needs a committed `packages.lock.json`.
- Projects that use MinVer need the checkout's full history (`fetch-depth: 0`).
- `test-timeout` uses the `--timeout` option of Microsoft.Testing.Platform, so the repository's
  `global.json` must select that test runner (`"test": { "runner": "Microsoft.Testing.Platform" }`).

See [troubleshooting](../docs/troubleshooting.md) for locked restore, timeout and cache failures.
