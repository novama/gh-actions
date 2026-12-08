# GH Actions

[![CI](https://github.com/novama/gh-actions/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/novama/gh-actions/actions/workflows/ci.yml?query=branch%3Amain)
[![Workflow Lint](https://github.com/novama/gh-actions/actions/workflows/workflow-lint.yml/badge.svg?branch=main)](https://github.com/novama/gh-actions/actions/workflows/workflow-lint.yml?query=branch%3Amain)
![Composite actions](https://img.shields.io/badge/GitHub%20Actions-composite-2088FF?logo=githubactions)

Reusable GitHub Actions for ***novama*** repositories. Each action lives in its own folder with an
`action.yml` and a README; `examples/` holds complete workflows that use them.

## Actions

| Action | What it does | Calling job needs |
| --- | --- | --- |
| [`choose-runners`](choose-runners/README.md) | Turns one mode per OS (`always`, `main`, `off`) into the runner list of a CI matrix | nothing |
| [`dotnet-build`](dotnet-build/README.md) | Sets up .NET from `global.json`, restores in locked mode, builds and tests in Release, optionally packs and uploads | `contents: read` |
| [`nuget-release`](nuget-release/README.md) | Publishes the package a `<PackageId>/v<semver>` tag names to nuget.org with Trusted Publishing and creates the GitHub release | `contents: write`, `id-token: write`, an environment |

## Examples

| Example | For |
| --- | --- |
| [`examples/dotnet-library/ci.yml`](examples/dotnet-library/ci.yml) | CI of a .NET library repository, with each OS turned on or off by a repository variable |
| [`examples/dotnet-library/release.yml`](examples/dotnet-library/release.yml) | Publishing one package per tag to nuget.org |

Start with the [consumer setup checklist](docs/consumer-setup.md). The examples are
complete workflows; copy them to the paths listed in that guide and customize the
package names and publishing settings before use. See [troubleshooting](docs/troubleshooting.md)
for common failures and [releasing this repository](docs/releasing.md) for maintainer steps.

## Using an action

***novama*** repositories use the major tag, which follows the latest compatible version:

This is a step excerpt; the complete workflows above include checkout and job settings.

```yaml
- uses: novama/gh-actions/dotnet-build@v1
```

During initial v1 testing, `@v1` is a moving development reference. After a stable
release is published, freeze a version by pinning its full commit SHA and keeping
the version as a comment; Dependabot (`github-actions` ecosystem) proposes updates.
For an annotated release tag, use the peeled `^{}` result to obtain the commit SHA.
For example, once `v1.0.0` is published:

```sh
git ls-remote --tags https://github.com/novama/gh-actions 'v1.0.0' 'v1.0.0^{}'
```

Use the SHA on the `refs/tags/v1.0.0^{}` line, rather than the annotated tag object's
SHA on the other line. Stable releases and the moving major tag are managed by the
[maintainer release procedure](docs/releasing.md).

## Versions

One version for the whole repository, `v<major>.<minor>.<patch>`, with a GitHub release and an
entry in [CHANGELOG.md](CHANGELOG.md). A version tag never moves once published. The major tag
(`v1`) moves to each new `v1.x.y`.

While v1 is first tested, only the `v1` tag exists and moves with each fix; prerelease tags
(`v1.0.0-rc.1`) mark points worth keeping and never move. `v1.0.0` is published, as an
immutable release, once the actions have worked in their first callers.

A new major version comes with any change a caller must react to: an input, output or action
removed or renamed, a default or behavior changed, more permissions required, or an operating
system dropped. New optional inputs are minor versions; fixes are patches.

## Development checks

Run the tests with Git Bash on Windows or Bash on Linux/macOS, with Python 3
available as `python3`:

```sh
bash .github/scripts/test-choose-runners.sh
bash .github/scripts/test-action-scripts.sh
bash .github/scripts/test-release-recovery.sh
python3 .github/scripts/test-compare-packages.py
```

CI builds, tests and packs the fixture on Linux and Windows on every run. ARM64
macOS is manual-only and disabled by default because of hosted runner capacity.
To include it, run `CI` manually in the Actions tab and select its macOS checkbox.
The same opt-in checkbox is available on `Example Smoke Test`; Linux and Windows
remain enabled for both workflows even on manual runs. The
`Example Smoke Test` workflow also runs adapted copies of both consumer examples
against the checked-out actions; its release job uses a read-only token and a dry run.
The repository's required checks exclude optional macOS jobs. Consumer workflow
templates and the `choose-runners` action retain their existing defaults; see the
[consumer setup guide](docs/consumer-setup.md) for those independent settings.
After editing an example, regenerate the smoke workflow and check it:

```sh
python3 .github/scripts/generate-example-smoke.py
python3 .github/scripts/generate-example-smoke.py --check
```

The generator uses only the Python 3.10+ standard library. Workflow lint checks that
the generated file matches the examples, lints the examples explicitly, and checks
the extracted action scripts with ShellCheck.

## License

MIT. See [LICENSE](LICENSE).
