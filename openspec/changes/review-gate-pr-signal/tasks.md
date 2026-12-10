# Tasks: review-gate-pr-signal

## 1. Signal workflow
- [x] 1.1 `git mv .github/workflows/review-submitted.yml .github/workflows/review-signal.yml`
- [x] 1.2 Set `name: Review signal`; add `pull_request` with `types: [opened, reopened, synchronize]` next to `pull_request_review`; keep `permissions: {}` and the single echo step (echo the event name and pull request number); rewrite the header comment as in design.md

## 2. Gate
- [ ] 2.1 `review-gate.yml`: remove the `pull_request_target` trigger; `workflow_run.workflows: [Review signal]`
- [ ] 2.2 Remove the `PR` env line and the `if [ -n "$PR" ]` branch so every run lists open pull requests; loop body unchanged
- [ ] 2.3 Rewrite the header comment's trigger list, adding why `pull_request_target` is not used (GitHub's default event policy on public repositories)

## 3. Verify
- [ ] 3.1 `actionlint` on both workflows if installed; otherwise note that they were reviewed by eye
- [ ] 3.2 `git grep -n 'Review submitted\|review-submitted\|pull_request_target' .github/` finds only the explanatory comment
- [ ] 3.3 Run the Orca gate (`orca-lc gate`)
- [ ] 3.4 Leave the post-merge check (a push to a pull request leads to a successful `workflow_run` gate run that sets `review-gate`) for after the user merges; note it in the report
