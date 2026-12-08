# Release the shared actions

This procedure releases `novama/gh-actions` itself. Its composite actions are
consumed from Git tags; this repository has no workflow that automatically publishes
its own releases. The [consumer release template](../examples/dotnet-library/release.yml)
publishes a consuming repository's NuGet packages and is not this release procedure.
The [sample library](../tests/dotnet-library/README.md) is never published.

## Version and tag names

| Ref | Purpose | May move? |
| --- | --- | --- |
| `v1.0.0-rc.1` | A specific shared-actions prerelease | No |
| `v1.0.0` | A specific stable shared-actions release | No |
| `v1` | The current compatible v1 actions; a development reference during initial testing | Yes, deliberately after review |
| `Acme.IO/v1.2.3` in a consumer repository | One consumer package release | No; handled by that repository's release workflow |

The actions share one repository version. Follow the [versioning policy](../README.md#versions)
when choosing major, minor or patch. Changes to runtime prerequisites must also be
reviewed for caller compatibility. Before the first stable v1 release, retain
prerelease tags for milestones and validate the actions in their first consumers.

## Maintainer checklist

1. Choose the version and prepare its section in [CHANGELOG.md](../CHANGELOG.md).
   Include caller-visible changes, compatibility requirements and migration steps.
   Merge the change through a pull request.
2. Check `CI`, `Workflow Lint` and `Example Smoke Test` on the exact `main` commit
   to be released. Confirm Linux and Windows jobs pass and the examples match their
   generated smoke workflow. ARM64 macOS is manual-only and not a required check;
   enable its checkbox in both workflows when validating macOS-specific changes.
   A green local test suite alone is insufficient.
3. Create an annotated `v<major>.<minor>.<patch>` tag (or a prerelease tag) on that
   tested commit. Verify the target commit and publish the tag; never reuse a
   published version tag for a correction.
4. Prepare a GitHub release for that exact version tag, with notes from the matching
   changelog section. Enable immutable release protection before stable publication.
   If attaching assets, finish them in a draft before publishing: GitHub locks the
   version tag and assets when an immutable release is published. See the official
   [immutable release guidance](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases).
5. After a stable release is published and verified, deliberately move its major
   tag (for example `v1`) to the same commit. Keep the major tag separate from the
   immutable version release; do not publish a release attached to `v1`.
   A prerelease must not replace an established stable major tag.
6. Verify the version tag, release notes and major tag all identify the intended
   code. Consumers pinned to a SHA update through their dependency process;
   consumers using the major tag receive its new target on their next run.

During initial v1 testing, the major tag may advance to reviewed fixes before a
stable version exists. This development exception ends when stable v1 is published.
Release publication, tag updates and repository settings are explicit maintainer
operations; running the local development checks does not perform them.
