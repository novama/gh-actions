# Troubleshooting

Start with the first failing step and its error message. Correct the cause before
rerunning; a dry-run release does not exercise authentication or remote release APIs.

## Build and runner selection

| Symptom | What to check | Resolution |
| --- | --- | --- |
| Locked restore fails after changing package versions | Project references, central package versions and committed lock files | Restore locally with the intended dependency changes, review the lock diff and commit it. Keep locked mode enabled in CI. |
| SDK setup fails or chooses an unexpected SDK | `global.json` path, version and roll-forward policy | Check `working-directory` and the SDK requested by that solution. |
| `dotnet test` rejects `--timeout` | The selected test runner | Select Microsoft.Testing.Platform with compatible tests, or omit `test-timeout` and retain the job timeout. |
| Cache setup cannot find a lock file | `<working-directory>/**/packages.lock.json` | Commit the project lock files and check the directory input. Caching is optional. |
| Cached restore reports NU1403 | SDK fallback folders and package source changes | Follow the fallback-folder guidance in the build README; restore locally and investigate source/content changes rather than discarding lock validation. |
| Build matrix is skipped | `count`, OS modes and manual checkboxes | Enable an OS. `count: 0` intentionally skips the matrix; it does not prove the code builds. |
| `main` mode runs on a feature branch | Workflow triggers | `main` excludes only `pull_request`; use `push.branches` to restrict pushes. |
| Required check remains pending | Required-check names, triggers and enabled OS modes | Require checks that run on every PR. Keep their names aligned with the applied ruleset. |
| Hosted macOS job never receives a runner | Runner acquisition errors and ARM64 capacity notices | This repository makes macOS manual-only and off by default; opt in through each workflow's macOS checkbox when needed. Linux and Windows remain mandatory. |

See [build inputs and caching](../dotnet-build/README.md) and
[runner selection](../choose-runners/README.md).

## Publishing and recovery

| Symptom | What to check | Resolution |
| --- | --- | --- |
| Tag rejected | Package pattern and version format | Use an allowed ID and `major.minor.patch[-prerelease]`, without numeric leading zeros, empty prerelease identifiers or build metadata. |
| Package project or changelog not found | `source-directory`, ID and filename | Use `<source-directory>/<ID>/<ID>.csproj` and a sibling `CHANGELOG.md`. |
| Expected package version not produced | Checkout commit, local tag and MinVer prefix | Fetch full history/tags; build the tagged commit with the package's `<ID>/v` prefix. Do not override the expected version to mask a mismatch. |
| Changelog section missing or empty | Exact version heading in the tagged commit | Add content under `## [version]` before tagging. For an already published tag, release a corrected new version. |
| OIDC login or NuGet push fails | `NUGET_USER`, job permissions, environment and policy identity/scope | Match the caller repository, workflow filename and environment to the nuget.org policy; check account/package access. A dry run cannot verify these settings. |
| GitHub API returns 401/403 or download fails | Calling token, `contents: write`, repository access and network | Correct access or the network failure; recovery stops before modifying assets. |
| Existing release asset differs | Packaged filenames and file contents | Reuse the original packages in the expected job layout or publish a new version. Timestamp/compression differences alone are allowed; existing assets are never replaced. |
| Existing release is a draft | Draft notes and attached packages | Review and complete the draft manually; the action does not publish an existing draft for you. |
| Immutable release is missing an asset | Published release contents | Publish a new version; the action cannot add assets to an immutable published release. |
| `python3` is unavailable during recovery | Self-hosted runner tools and PATH | Install Python 3 and expose it as `python3` before calling the action. |
| Concurrent upload fails | Another run for the same release | Let that run finish, then rerun. Existing matching assets are verified, and only missing ones are uploaded. |

NuGet's `--skip-duplicate` skips an existing version without checking its contents.
GitHub asset verification does not establish that an existing nuget.org package is
identical. See [release limitations and recovery](../nuget-release/README.md).
