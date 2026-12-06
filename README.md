# gh-actions

[![CI](https://github.com/novama/gh-actions/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/novama/gh-actions/actions/workflows/ci.yml?query=branch%3Amain)
[![Workflow Lint](https://github.com/novama/gh-actions/actions/workflows/workflow-lint.yml/badge.svg?branch=main)](https://github.com/novama/gh-actions/actions/workflows/workflow-lint.yml?query=branch%3Amain)
![Composite actions](https://img.shields.io/badge/GitHub%20Actions-composite-2088FF?logo=githubactions)
[![License MIT](https://img.shields.io/github/license/novama/gh-actions)](LICENSE)

Reusable GitHub Actions for novama repositories. Each action lives in its own folder with an
`action.yml` and a README; `examples/` holds complete workflows that use them. The conventions
these files follow are in the `github-actions-conventions` skill (`novama/ai-skills`).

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

## Using an action

novama repositories use the major tag, which follows the latest compatible version:

```yaml
- uses: novama/gh-actions/dotnet-build@v1
```

To freeze a version instead, pin the commit of its release and keep the version as a comment
(`@<commit-sha> # v1.0.0`); Dependabot (`github-actions` ecosystem) proposes updates. Find the
commit with `git ls-remote --tags https://github.com/novama/gh-actions v1.0.0`.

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

## Changing this repository

1. Follow the `github-actions-conventions` and `git-conventions` skills.
2. Every action has a header, a README with inputs, outputs, permissions and limitations, and a
   test in [`.github/workflows/ci.yml`](.github/workflows/ci.yml) that runs it the way callers do.
3. A new action's folder is added to `.github/dependabot.yml`.

## License

MIT. See [LICENSE](LICENSE).
