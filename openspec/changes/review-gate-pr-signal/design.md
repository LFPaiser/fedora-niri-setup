# Design: review-gate-pr-signal

## Context

`review-gate.yml` sets the `review-gate` commit status that the `main`
ruleset requires. It has three triggers: `pull_request_target`
(opened, reopened, synchronize), `workflow_run` on `Review submitted`, and
`workflow_dispatch`. `review-submitted.yml` (`Review submitted`) runs on
`pull_request_review` with `permissions: {}` and only exists so its
completion fires the gate's `workflow_run`.

Evidence (2026-12-10):

- `pull_request_target` runs 48628716181, 48625658872 and 48609662925:
  `startup_failure`, 0 jobs, check suite with 0 check runs. `gh run view`
  says only "likely failed because of a workflow file issue"; the run page's
  one annotation says GitHub restricts `pull_request_target` on public
  repositories by default and asks for an Actions policy.
- `workflow_dispatch` runs on `main` (48628875759, 48625812430, 48621880112,
  48594003338) succeed with the same file.
- `GET repos/LFPaiser/fedora-niri-setup/actions/policies`
  (API version 2026-03-10): `{"total_count":0,"policies":[]}`. The repository
  is public, so GitHub's default event policy applies. Per GitHub's
  "Securely using pull_request_target" page, that policy blocks
  `pull_request_target` in public repositories without an event policy of
  their own, regardless of fork or author.
- `Review submitted` has never run and the gate has never run from
  `workflow_run`: no review has been submitted since #391. That path is
  untested in production.
- Actions permissions: `default_workflow_permissions: read`; the gate's
  `permissions:` block grants `statuses: write`, which `workflow_run` and
  `workflow_dispatch` runs receive (they run in the base repository's
  context).

## Goals / Non-Goals

Goals:
- Opening, reopening or pushing to a pull request sets `review-gate` without
  a manual dispatch.
- Keep the design of #391: `main`'s copy decides, nothing from the pull
  request is checked out or executed with a write token.

Non-Goals:
- Changing who passes the gate.
- Changing repository settings or adding an Actions policy.
- Evaluating only the triggering pull request on `workflow_run` runs.

## Design

### Signal workflow

`review-submitted.yml` is moved with `git mv` to `review-signal.yml`:

- `name: Review signal`
- `on:` `pull_request` with `types: [opened, reopened, synchronize]`, and
  `pull_request_review` with `types: [submitted, edited, dismissed]`.
- `permissions: {}`, one job `signal` on `ubuntu-latest`, one `run:` step
  that echoes the event and pull request number. No checkout, no secrets.
- The header comment says it runs the pull request's copy with no
  permissions, decides nothing, and exists so its completion starts
  `review-gate.yml` through `workflow_run`.

### Gate

`review-gate.yml`:

- `on:` drops `pull_request_target`; `workflow_run.workflows` becomes
  `[Review signal]`; `types: [completed]` and `workflow_dispatch` stay.
- The `PR` env line and the `if [ -n "$PR" ]` branch go: with no
  `pull_request_target`, `github.event.pull_request` is always empty, and
  every run lists the open pull requests. The loop body is unchanged.
- The header comment's trigger list is rewritten to match, and gains one
  line on why `pull_request_target` is not used (GitHub's default policy on
  public repositories), so it is not reintroduced.
- `permissions`, `concurrency` and the evaluation logic are unchanged.

`workflow_run` fires whatever the signal run's conclusion, so a failed or
cancelled signal still re-evaluates. Concurrency group `review-gate` with
`cancel-in-progress: false` keeps one run going and one pending; a newer
pending run replaces an older one, which loses nothing because each run
re-reads every open pull request's current head.

## Verification

Before merge, only static checks are possible: `workflow_run` workflows run
from the default branch, so neither the new trigger nor the renamed signal
can fire from this branch.

- `actionlint` on both workflows if installed; otherwise review by eye.
- `git grep -n 'Review submitted\|review-submitted\|pull_request_target'
  .github/` finds nothing except the explanatory comment in
  `review-gate.yml`.

After merge (reported, not part of apply):

- The merge commit's `main` has the new files. Push to any open pull request:
  `gh run list --workflow review-signal.yml` shows a `pull_request` run, then
  `gh run list --workflow review-gate.yml` shows a `workflow_run` run that
  succeeds and sets `review-gate` on that pull request's head.
- This change's own pull request still needs the manual dispatch once.

## Decisions

- Cause: GitHub's default Actions event policy blocks `pull_request_target` on this public repository, which has no policy of its own; the workflow file is not at fault — decided: propose (found in exploration)
- Drop `pull_request_target`; pull request events reach the gate through `workflow_run` from a `pull_request` signal; the gate still runs `main`'s copy, checks nothing out, re-evaluates every open pull request; no Actions policy or repository setting is added — decided: user (accepted recommendation, Q1)
- One signal workflow for pull request and review events: `review-submitted.yml` renamed to `review-signal.yml`, name `Review signal`, `permissions: {}` — decided: user (accepted recommendation, Q3)
- Add a `review-gate` capability spec for the trigger contract — decided: user (accepted recommendation, Q2)
- Who passes the gate is unchanged — decided: user (confirmed in the read-back)
- Accepted cost: a first-time contributor's fork pull request waits for a maintainer to approve the signal run — decided: user (confirmed in the read-back)
- Accepted cost: a pull request that deletes or breaks `review-signal.yml` starts no gate run of its own; since every gate run re-evaluates all open pull requests, it gets a status, and success under the unchanged rule (opened by the owner, or approved at the head commit), only when another pull request's signal or a manual dispatch runs the gate. Removing the signal delays the status and bypasses no review. The read-back said such a pull request never gets success, which the workflow does not give — decided: propose (restated from a code review finding; workflow and gate policy unchanged)
- Remove the `PR` env and its single-pull-request branch, since no trigger left carries a pull request — decided: propose (follows from Q1)
- The gate's header comment records why `pull_request_target` is not used — decided: propose (recommended; keeps it from coming back)

## Risks

- The `workflow_run` path has never run in production. A mistake there shows
  up only after merge; the manual dispatch stays as the fallback.
- FDRN-300's open `ci-shellcheck` proposal names `review-submitted.yml`;
  whichever change lands second updates that line.
- A pull request from a fork gets its signal only after a maintainer
  approves the workflow run when the contributor is new, per the repository's
  fork approval setting; until then `review-gate` is absent and the merge is
  blocked.
