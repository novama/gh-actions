#!/usr/bin/env python3
# =============================================================================
# Generate Example Smoke Test
#
# Purpose:  Derive a runnable workflow from the consumer examples, using the
#           checked-out actions and fixture, with publishing disabled.
# Usage:    python3 .github/scripts/generate-example-smoke.py [--check]
# =============================================================================
import argparse
from pathlib import Path


def replace_once(text, old, new):
    """Fail on template drift rather than silently omitting a safety override."""
    if text.count(old) != 1:
        raise ValueError(f"Expected exactly one occurrence of {old!r}")
    return text.replace(old, new, 1)


def generate(root):
    examples = root / "examples/dotnet-library"
    ci = (examples / "ci.yml").read_text(encoding="utf-8")
    release = (examples / "release.yml").read_text(encoding="utf-8")
    # Keep the example's triggers, expressions, matrix and build steps intact.
    ci = ci[ci.index("name: CI\n"):]
    ci = replace_once(ci, "name: CI\n", "name: Example Smoke Test\n")
    # Keep Linux and Windows mandatory in this repository's smoke test.
    # Consumer templates retain their own configurable runner policy.
    for os_name in ("linux", "windows"):
        ci = replace_once(
            ci,
            f"      {os_name}:\n        description: Build and test on {os_name.capitalize()}\n"
            "        type: boolean\n        default: true\n",
            "",
        )
        ci = replace_once(
            ci,
            f"          {os_name}: ${{{{ github.event_name == 'workflow_dispatch' && "
            f"(inputs.{os_name} && 'always' || 'off') || vars.CI_{os_name.upper()} || 'always' }}}}",
            f"          {os_name}: always",
        )
    ci = replace_once(
        ci,
        "      macos:\n        description: Build and test on macOS\n"
        "        type: boolean\n        default: true\n",
        "      macos:\n        description: Also test on macOS ARM64 (runner queues may be slow)\n"
        "        type: boolean\n        default: false\n",
    )
    ci = replace_once(ci, "vars.CI_MACOS || 'main'", "'off'")
    ci = replace_once(
        ci,
        "          # A manual run follows its checkboxes; other events follow the variables.",
        "          # Linux/Windows always run; macOS is enabled only by the manual checkbox.",
    )
    ci = replace_once(
        ci, "          test-timeout: 10m",
        "          working-directory: tests/dotnet-library\n          test-timeout: 10m",
    )
    release = release[release.index("  release:\n"):]
    release = replace_once(release, "name: Publish ${{ github.ref_name }}", "name: Test release example (dry run)")
    release = replace_once(release, "    environment: nuget\n", "")
    release = replace_once(
        release,
        "      contents: write # create the GitHub release\n      id-token: write # OIDC token for nuget.org Trusted Publishing",
        "      contents: read",
    )
    release = replace_once(
        release, "      - name: Build and test\n",
        "      - name: Tag the fixture locally\n        run: git tag Sample/v1.0.0\n\n      - name: Build and test\n",
    )
    release = replace_once(
        release, "          test-timeout: 10m",
        "          working-directory: tests/dotnet-library\n          test-timeout: 10m",
    )
    release = replace_once(
        release,
        "          package-pattern: '^Contoso(\\.[A-Za-z]+)*$'\n          nuget-user: ${{ vars.NUGET_USER }}",
        "          package-pattern: '^Sample$'\n          tag: Sample/v1.0.0\n          source-directory: tests/dotnet-library/src\n          dry-run: 'true'",
    )
    text = ci.rstrip() + "\n\n" + release
    for action in ("choose-runners", "dotnet-build", "nuget-release"):
        old = f"novama/gh-actions/{action}@v1 # first-party: moving major tag"
        if old not in text:
            raise ValueError(f"Missing action reference: {old}")
        text = text.replace(old, f"./{action}")
    # A local action requires checkout even in the example's content-free plan job.
    text = replace_once(
        text, "    permissions: {}\n", "    permissions:\n      contents: read\n",
    )
    text = replace_once(
        text, "    steps:\n      - name: Choose operating systems\n",
        "    steps:\n      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1\n        with:\n          persist-credentials: false\n\n      - name: Choose operating systems\n",
    )
    header = """# =============================================================================
# Example Smoke Test (generated; do not edit)
#
# Purpose:  Run the consumer CI and release examples against local actions.
# Triggers: pull requests, pushes to main, manual runs.
# Requires: nothing beyond the read-only token; publishing is a dry run.
# Notes:    Regenerate with python3 .github/scripts/generate-example-smoke.py.
#           Linux/Windows always run; ARM64 macOS is manual-only, off by default.
# =============================================================================

"""
    return header + text.rstrip() + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    target = root / ".github/workflows/example-smoke.yml"
    expected = generate(root)
    if args.check:
        if not target.exists() or target.read_text(encoding="utf-8") != expected:
            parser.exit(1, "Example smoke workflow is stale; run this script without --check.\n")
        print("Example smoke workflow matches the consumer templates.")
    else:
        target.write_text(expected, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
