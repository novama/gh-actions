# Choose Runners

Turns one mode per operating system into the list of runners a CI run uses, so a repository can
turn Linux, Windows or macOS on and off with repository variables instead of editing its
workflow. A typical reason: macOS minutes cost ten times Linux minutes in private repositories,
so macOS runs only on pushes to `main` and manual runs.

| Mode | Runs on |
| --- | --- |
| `always` | Every event, pull requests included |
| `main` | Every event except pull requests (pushes to `main`, tags, manual runs, schedules) |
| `off` | Never |

`main` is an event filter, not a branch check. It also enables feature-branch pushes
and manual runs on other branches if the calling workflow allows those events.
The example's `push.branches: [main]` setting supplies the branch restriction.
Only the exact `pull_request` event is excluded; use the documented example triggers.

## Usage

Copy the complete [CI workflow](../examples/dotnet-library/ci.yml) to
`.github/workflows/ci.yml` in the consuming repository. It includes triggers,
permissions, concurrency, runner selection, checkout, build/test steps and packing
on the primary runner. Follow the [consumer setup checklist](../docs/consumer-setup.md)
for the .NET project files it expects.

Set `CI_LINUX`, `CI_WINDOWS` and `CI_MACOS` repository variables to choose the modes.
Manual runs use the workflow's checkboxes instead. If all selected modes disable
runners, the example skips its build matrix using the `count` output.

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `linux` | no | `always` | When Linux runs: `always`, `main` or `off` |
| `windows` | no | `always` | When Windows runs: `always`, `main` or `off` |
| `macos` | no | `main` | When macOS runs: `always`, `main` or `off` |
| `linux-runner` | no | `ubuntu-latest` | Runner label used for Linux |
| `windows-runner` | no | `windows-latest` | Runner label used for Windows |
| `macos-runner` | no | `macos-latest` | Runner label used for macOS |

## Outputs

| Output | Description |
| --- | --- |
| `runners` | JSON list of runner labels, Linux first, then Windows, then macOS; `[]` when none |
| `count` | Number of labels in the list |
| `primary` | The first label, for steps that must run once (packing); empty when none |

## Permissions and secrets

None. The action reads only its inputs and the event name.

## Limitations

- A mode other than `always`, `main` or `off` fails the step. Runner labels may contain only
  letters, digits, `.`, `_` and `-`.
- When every OS is `off` the action warns and returns `[]`; skip the matrix job with
  `if: needs.plan.outputs.count != '0'`, because a matrix cannot be empty.
- Branch protection should require only the operating systems that run on pull requests: a
  required check that never runs keeps the pull request waiting.

See [troubleshooting](../docs/troubleshooting.md) for skipped matrices and pending checks.
