# Set up a consuming .NET repository

Use this checklist when adopting the shared actions in another repository. The
complete [CI](../examples/dotnet-library/ci.yml) and
[release](../examples/dotnet-library/release.yml) examples are the source templates;
the shared repository lints them and runs adapted copies in its smoke workflow.

## Build and test

1. Put `global.json` and a solution in the directory the action builds. Its
   `working-directory` defaults to the repository root. Commit a `packages.lock.json`
   for every project; generate or update these with a reviewed local restore before
   relying on CI's locked restore. The [sample library](../tests/dotnet-library/README.md)
   shows one compatible layout, including central package management.
2. Ensure the SDK in `global.json` can build every target framework. The templates
   pass `test-timeout`, so select Microsoft.Testing.Platform in `global.json` and
   use compatible test projects. If using another test runner, omit `test-timeout`.
3. Copy [ci.yml](../examples/dotnet-library/ci.yml) to `.github/workflows/ci.yml`.
   For a nested solution, set `working-directory` on the `dotnet-build` step.
   Keep `fetch-depth: 0` when versioning with MinVer.
4. Optionally set `CI_LINUX`, `CI_WINDOWS` and `CI_MACOS` repository variables to
   `always`, `main` or `off`. Defaults are Linux/Windows `always`, macOS `main`.
   Here `main` means every event except `pull_request`; the workflow's triggers
   determine which branches can run. Manual checkboxes override these variables.
5. Keep at least one OS enabled for pull requests if every PR must build and test.
   When configuring required checks, select only jobs that run on every PR.
   The template deliberately skips the build matrix when no OS is selected.
6. Run CI on a pull request and inspect the package artifact. Enable optional
   [NuGet caching](../dotnet-build/README.md#optional-nuget-caching) only after
   comparing cold and warm job durations for your repository.

## Publish packages

1. Use one source folder per package: `src/Acme.IO/Acme.IO.csproj` with
   `src/Acme.IO/CHANGELOG.md`, for example. The folder, project filename and package
   ID must match the ID in the tag. Set MinVer's tag prefix to `Acme.IO/v` for that
   project. Set `source-directory` on `nuget-release` if the source root is different.
2. Copy [release.yml](../examples/dotnet-library/release.yml) to
   `.github/workflows/release.yml`. Replace the example's `Contoso` package pattern
   with an anchored Bash regular expression matching your package IDs.
   For a nested solution, also set `working-directory` on its build step.
3. Configure the following values before a publishing run:

| Location | Value to configure |
| --- | --- |
| GitHub repository variable `NUGET_USER` | nuget.org account name used for Trusted Publishing |
| GitHub environment | `nuget`, matching `environment: nuget` in the template |
| Environment restrictions | Allowed release tags; required reviewers when more than one person can push tags |
| nuget.org Trusted Publishing policy | Actual repository owner/name, caller workflow filename `release.yml`, environment `nuget`, and appropriate package ownership/scope |
| Calling job permissions | `contents: write` for GitHub releases and `id-token: write` for OIDC, as declared in the template |
| Recovery runtime | Python 3 available as `python3` on self-hosted runners |

The policy identifies the consuming repository and workflow, where the composite
action executes. Follow Microsoft's [Trusted Publishing setup instructions](https://learn.microsoft.com/en-us/nuget/nuget-org/trusted-publishing)
for the nuget.org configuration. No stored NuGet API key is needed.

4. Add a nonempty changelog section such as `## [1.2.3]` before releasing. Build,
   test and commit that change through the normal pull request process.
5. Create an annotated tag such as `Acme.IO/v1.2.3` on the intended commit and push
   that tag when ready to publish. This starts the release workflow. A prerelease
   uses a tag such as `Acme.IO/v1.2.3-rc.1`; do not use leading zeros in numeric
   identifiers or append build metadata.
6. Check the workflow summary, nuget.org package and GitHub release assets. Use the
   [recovery guide](../nuget-release/README.md#recovering-a-release) for interrupted runs.

For a pre-publication check, call `nuget-release` with `dry-run: 'true'` and an
explicit tag checked out and built in the same job. A dry run validates and packs
without logging in, pushing or creating a release. It does not validate OIDC policy
settings, NuGet access or the GitHub release recovery API path.
