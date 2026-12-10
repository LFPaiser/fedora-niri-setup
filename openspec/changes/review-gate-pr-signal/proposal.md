# Review gate: reach pull request events without `pull_request_target`

Ticket: FDRN-393 (GitHub issue #393)

## Why

The ruleset on `main` requires the `review-gate` commit status, which
`.github/workflows/review-gate.yml` (#391) sets. Every run it gets from
`pull_request_target` ends in `startup_failure` with 0 jobs (runs 48628716181,
48625658872, 48609662925), so no pull request gets the status by itself and
each merge needs `gh workflow run review-gate.yml --ref main` by hand.

The cause is not the workflow file. The run page carries one annotation:

> GitHub restricts `pull_request_target` on public repositories by default. To
> allow the event trigger, configure an Actions policy.

The repository is public and has no Actions policy of its own
(`GET /repos/LFPaiser/fedora-niri-setup/actions/policies` returns
`total_count: 0`), so GitHub's default event policy applies, and it blocks
only `pull_request_target`. `workflow_dispatch` runs on `main` succeed with
the same file.

## What Changes

- `.github/workflows/review-gate.yml`: drop the `pull_request_target`
  trigger. Pull request events reach the gate the way reviews already do:
  through `workflow_run` on a signal workflow's completion. The gate keeps
  running `main`'s copy with its write token, checks nothing out, and
  re-evaluates every open pull request. `workflow_run` now names
  `[Review signal]`. The `PR` env and its single-pull-request branch go,
  since no remaining trigger carries a pull request.
- `.github/workflows/review-submitted.yml` is renamed to
  `.github/workflows/review-signal.yml`, workflow name `Review signal`. It
  runs on `pull_request` (opened, reopened, synchronize) as well as
  `pull_request_review` (submitted, edited, dismissed), keeps
  `permissions: {}` and its one echo step, and decides nothing.
- Who passes the gate does not change.
- No repository or Actions policy setting changes.

## Capabilities

### New Capabilities

- `review-gate`: when the `review-gate` status is evaluated, which copy of
  the gate decides, and that no pull request event needs a manual dispatch.

### Modified Capabilities

None.

## Impact

- Changed: `.github/workflows/review-gate.yml`.
- Renamed and changed: `.github/workflows/review-submitted.yml` →
  `.github/workflows/review-signal.yml`.
- New: `openspec/changes/review-gate-pr-signal/`.
- `openspec/changes/ci-shellcheck/proposal.md` (FDRN-300, open) lists
  `review-submitted.yml` by name; whichever lands second restates it.
- The gate takes effect only once the change is on `main`: `workflow_run`
  workflows run from the default branch. Until then the manual dispatch stays
  the workaround, including for this change's own pull request.
