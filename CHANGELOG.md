# Changelog

All notable changes to this repository. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the repository follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

Published as `v1.0.0` once the actions have worked in their first callers; until then the `v1`
tag moves with each fix.

### Added

- Offline script tests for build input validation, release tag parsing, changelog
  extraction and package/version mismatches.
- A generated smoke-test workflow that exercises the consumer examples against local
  actions, with a read-only dry-run release and a CI check for template drift.
- Packing and artifact-path checks on every supported operating system, and explicit
  linting of the example workflows and extracted action scripts.

- `choose-runners`: one mode per operating system (`always`, `main`, `off`) becomes the runner
  list of a CI matrix, so repositories turn operating systems on and off with repository variables.
- `dotnet-build`: sets up .NET from `global.json`, restores in locked mode, builds and tests in
  Release, optionally installs Homebrew packages on macOS, and optionally packs and uploads the
  packages.
  Its `test-timeout` input limits how long the tests may run, so a hung test fails in minutes.
- `nuget-release`: publishes the package a `<PackageId>/v<semver>` tag names to nuget.org with
  Trusted Publishing and creates the GitHub release from the package's CHANGELOG section; a dry
  run checks everything without publishing.
- Examples for the CI and release workflows of a .NET library repository.
