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

## Usage

```yaml
on:
  pull_request:
  push:
    branches: [main]
  workflow_dispatch:
    inputs:
      macos:
        description: Build and test on macOS
        type: boolean
        default: true

jobs:
  plan:
    runs-on: ubuntu-latest
    permissions: {}
    timeout-minutes: 5
    outputs:
      runners: ${{ steps.choose.outputs.runners }}
      count: ${{ steps.choose.outputs.count }}
    steps:
      - id: choose
        uses: novama/gh-actions/choose-runners@v1
        with:
          linux: ${{ vars.CI_LINUX || 'always' }}
          windows: ${{ vars.CI_WINDOWS || 'always' }}
          # A manual run follows its checkbox; other events follow the variable.
          macos: ${{ github.event_name == 'workflow_dispatch' && (inputs.macos && 'always' || 'off') || vars.CI_MACOS || 'main' }}

  build:
    needs: plan
    if: needs.plan.outputs.count != '0'
    runs-on: ${{ matrix.os }}
    strategy:
      fail-fast: false
      matrix:
        os: ${{ fromJSON(needs.plan.outputs.runners) }}
```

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
