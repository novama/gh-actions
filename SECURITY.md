# Security policy

## Supported versions

Security fixes go to the latest release of the current major version, and its major tag (`v1`)
moves to that release (until `v1.0.0` is published, fixes move `v1` directly). Callers that pin a
commit SHA get the fix through Dependabot. Earlier releases and earlier major versions are not
fixed.

## Reporting a vulnerability

Please do not report security problems in a public issue. Report them privately through GitHub:
open the repository's **Security** tab and choose **Report a vulnerability**.

Include:

1. The action and the version or commit you use.
2. What an attacker can do, and under which conditions: for example a workflow input or event that
   reaches a shell, a token or permission that is exposed, or a published artifact that can be
   replaced.
3. A workflow or steps that reproduce the problem.

Reports are handled on a best-effort basis by a single maintainer. A confirmed vulnerability is fixed
in a new release, described in the CHANGELOG and in a GitHub security advisory.
