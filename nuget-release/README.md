# NuGet Release

Publishes the package that a tag names, for repositories with one MinVer tag prefix per package
(`<PackageId>/v<semver>`, for example `Viga.IO/v1.1.0`):

1. Checks the tag: a package ID that matches `package-pattern`, a semantic version, and
   `<source-directory>/<PackageId>/<PackageId>.csproj` and `CHANGELOG.md` present.
2. Packs that project and checks that MinVer produced exactly that version.
3. Takes the version's section of the CHANGELOG (`## [1.1.0]` up to the next `## [`) as release
   notes; a missing or empty section fails the release.
4. Logs in to nuget.org with Trusted Publishing (OIDC, a key valid for about an hour), pushes the
   package and its symbols, and creates the GitHub release with the packages attached.
   If the release already exists, it verifies existing package contents and uploads only
   missing packages, preserving existing notes and assets.

It is a composite action, not a reusable workflow, on purpose: it runs inside the caller's job,
so the OIDC token names the caller's repository, workflow file and environment, which is what the
nuget.org Trusted Publishing policy checks.

## Usage

Copy the complete [release workflow](../examples/dotnet-library/release.yml) to
`.github/workflows/release.yml` in the consuming repository. Follow the
[consumer setup checklist](../docs/consumer-setup.md) to configure the package
pattern, `NUGET_USER`, publishing environment and nuget.org policy. The example
includes triggers, concurrency, permissions, pinned checkout, build/test and publish.

The example uses `Contoso` package IDs: replace its `package-pattern` with an anchored
expression for your IDs before use. For a package named `Acme.IO`, for example,
`'^Acme(\.[A-Za-z0-9]+)*$'` accepts `Acme` and dotted child IDs such as `Acme.IO`.

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `tag` | no | `github.ref_name` | The release tag, `<PackageId>/v<semver>` |
| `package-pattern` | no | any dotted identifier | Bash regular expression every package ID must match |
| `source-directory` | no | `src` | Folder with one subfolder per package |
| `nuget-user` | yes, unless `dry-run` | `''` | nuget.org account of the Trusted Publishing policy |
| `github-token` | no | `github.token` | Token that creates the GitHub release |
| `dry-run` | no | `'false'` | `'true'` checks and packs but does not log in, push or create the release |

## Outputs

| Output | Description |
| --- | --- |
| `package` | Package ID from the tag |
| `version` | Version from the tag |

## Permissions and secrets

- The calling job: `contents: write` and `id-token: write`, and an `environment` named in the
  Trusted Publishing policy. No API key or other secret.
- One-time setup on nuget.org: a Trusted Publishing policy with the repository owner, the
  repository, the caller's workflow file name (for example `release.yml`) and the environment.

## Limitations

- The solution must already be built in Release in the same job (run `dotnet-build` first).
- Recovery of existing releases requires Python 3 on PATH as `python3` (included on
  GitHub-hosted runners); comparison uses only the standard library.
- One package per tag. Releasing several packages means pushing several tags.
- Tags accept `major.minor.patch` with an optional SemVer prerelease (such as
  `1.2.3-rc.1`). Numeric identifiers cannot have leading zeros, and prerelease
  identifiers cannot be empty. Build metadata (`+build`) is unsupported because
  NuGet removes it from normalized package names.
- The remote tag must already exist; release creation uses `--verify-tag`.
- `--skip-duplicate` makes a repeated NuGet push a no-op. It does not verify the
  contents of an existing package on nuget.org.

## Recovering a release

Rerunning a partially completed job can finish missing GitHub asset uploads. The
action downloads and compares every existing expected asset before uploading any
missing ones. It never replaces assets, edits release notes or publishes an existing
draft. An identical completed release succeeds without a GitHub write.

Recovery compares entry names and file contents, ignoring ZIP timestamps, entry order
and compression. Invalid archives, duplicate entries and changed files fail verification.
If rebuilding changes packaged files, reuse the original packages in the same job layout
or publish a new version. An immutable release can be verified but cannot receive
missing assets. Draft releases require manual review and publication. API and download
errors fail the job, and concurrent uploads fail safely without overwriting files.

See [troubleshooting](../docs/troubleshooting.md) for publishing and recovery errors.
